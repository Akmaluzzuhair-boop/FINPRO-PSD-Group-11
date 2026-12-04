library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity traffic_fsm is
    port (
        clk           : in  std_logic;
        rst           : in  std_logic;
        tick_1hz      : in  std_logic;
        ns_green_time : in  unsigned(7 downto 0);
        ew_green_time : in  unsigned(7 downto 0);
        emerg_req     : in  std_logic;
        emerg_dir     : in  std_logic_vector(1 downto 0);
        emerg_clear   : out std_logic;
        -- Output 3-bit per arah: bit(2)=Merah, bit(1)=Kuning, bit(0)=Hijau
        light_north   : out std_logic_vector(2 downto 0);
        light_south   : out std_logic_vector(2 downto 0);
        light_east    : out std_logic_vector(2 downto 0);
        light_west    : out std_logic_vector(2 downto 0);
        -- Output indikator onboard Zybo Z7-10
        dir_leds      : out std_logic_vector(3 downto 0); -- LD3=Barat, LD2=Timur, LD1=Selatan, LD0=Utara
        rgb_out       : out std_logic_vector(2 downto 0); -- bit(2)=R, bit(1)=G, bit(0)=B
        -- Output monitoring untuk Zynq PS
        countdown_out : out unsigned(7 downto 0);
        state_code    : out std_logic_vector(3 downto 0)
    );
end entity traffic_fsm;

architecture Behavioral of traffic_fsm is
    constant YELLOW_TIME : unsigned(7 downto 0) := to_unsigned(3, 8);
    constant ALLRED_TIME : unsigned(7 downto 0) := to_unsigned(2, 8);
    constant EMERG_TIME  : unsigned(7 downto 0) := to_unsigned(10, 8);

    constant L_RED    : std_logic_vector(2 downto 0) := "100";
    constant L_YELLOW : std_logic_vector(2 downto 0) := "010";
    constant L_GREEN  : std_logic_vector(2 downto 0) := "001";

    type state_t is (
        S_NS_GREEN,
        S_NS_YELLOW,
        S_ALL_RED_TO_EW,
        S_EW_GREEN,
        S_EW_YELLOW,
        S_ALL_RED_TO_NS,
        S_ALL_RED_TO_EMERG,
        S_EMERG_GREEN,
        S_EMERG_YELLOW,
        S_ALL_RED_FROM_EMERG
    );

    signal state       : state_t := S_NS_GREEN;
    signal timer       : unsigned(7 downto 0) := to_unsigned(5, 8);
    signal resume_to_ew : std_logic := '1'; -- Menyimpan giliran fase normal berikutnya
begin
    -- Proses Sekuensial FSM & Countdown
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state        <= S_NS_GREEN;
                timer        <= to_unsigned(5, 8);
                resume_to_ew <= '1';
                emerg_clear  <= '0';
            else
                emerg_clear <= '0';

                if tick_1hz = '1' then
                    if timer > 1 then
                        timer <= timer - 1;
                    else
                        case state is
                            when S_NS_GREEN =>
                                state <= S_NS_YELLOW;
                                timer <= YELLOW_TIME;

                            when S_NS_YELLOW =>
                                if emerg_req = '1' then
                                    resume_to_ew <= '1';
                                    state        <= S_ALL_RED_TO_EMERG;
                                    timer        <= ALLRED_TIME;
                                else
                                    state <= S_ALL_RED_TO_EW;
                                    timer <= ALLRED_TIME;
                                end if;

                            when S_ALL_RED_TO_EW =>
                                if emerg_req = '1' then
                                    resume_to_ew <= '1';
                                    state        <= S_EMERG_GREEN;
                                    timer        <= EMERG_TIME;
                                else
                                    state <= S_EW_GREEN;
                                    timer <= ew_green_time;
                                end if;

                            when S_EW_GREEN =>
                                state <= S_EW_YELLOW;
                                timer <= YELLOW_TIME;

                            when S_EW_YELLOW =>
                                if emerg_req = '1' then
                                    resume_to_ew <= '0';
                                    state        <= S_ALL_RED_TO_EMERG;
                                    timer        <= ALLRED_TIME;
                                else
                                    state <= S_ALL_RED_TO_NS;
                                    timer <= ALLRED_TIME;
                                end if;

                            when S_ALL_RED_TO_NS =>
                                if emerg_req = '1' then
                                    resume_to_ew <= '0';
                                    state        <= S_EMERG_GREEN;
                                    timer        <= EMERG_TIME;
                                else
                                    state <= S_NS_GREEN;
                                    timer <= ns_green_time;
                                end if;

                            when S_ALL_RED_TO_EMERG =>
                                state <= S_EMERG_GREEN;
                                timer <= EMERG_TIME;

                            when S_EMERG_GREEN =>
                                state <= S_EMERG_YELLOW;
                                timer <= YELLOW_TIME;

                            when S_EMERG_YELLOW =>
                                state       <= S_ALL_RED_FROM_EMERG;
                                timer       <= ALLRED_TIME;
                                emerg_clear <= '1';

                            when S_ALL_RED_FROM_EMERG =>
                                if resume_to_ew = '1' then
                                    state <= S_EW_GREEN;
                                    timer <= ew_green_time;
                                else
                                    state <= S_NS_GREEN;
                                    timer <= ns_green_time;
                                end if;
                        end case;
                    end if;
                end if;
            end if;
        end if;
    end process;

    -- Proses Kombinasional Output Lampu (Safety Interlock: Default Semua Merah)
    process(state, emerg_dir)
    begin
        light_north <= L_RED;
        light_south <= L_RED;
        light_east  <= L_RED;
        light_west  <= L_RED;
        dir_leds    <= "0000";
        rgb_out     <= "100"; -- Default Merah (All-Red)
        state_code  <= "0000";

        case state is
            when S_NS_GREEN =>
                light_north <= L_GREEN;
                light_south <= L_GREEN;
                dir_leds    <= "0011"; -- LD0 (Utara) & LD1 (Selatan)
                rgb_out     <= "010";  -- Hijau
                state_code  <= "0000";

            when S_NS_YELLOW =>
                light_north <= L_YELLOW;
                light_south <= L_YELLOW;
                dir_leds    <= "0011";
                rgb_out     <= "110";  -- Kuning (Merah + Hijau)
                state_code  <= "0001";

            when S_ALL_RED_TO_EW =>
                dir_leds    <= "0000";
                rgb_out     <= "100";  -- Merah
                state_code  <= "0010";

            when S_EW_GREEN =>
                light_east  <= L_GREEN;
                light_west  <= L_GREEN;
                dir_leds    <= "1100"; -- LD2 (Timur) & LD3 (Barat)
                rgb_out     <= "010";  -- Hijau
                state_code  <= "0011";

            when S_EW_YELLOW =>
                light_east  <= L_YELLOW;
                light_west  <= L_YELLOW;
                dir_leds    <= "1100";
                rgb_out     <= "110";  -- Kuning
                state_code  <= "0100";

            when S_ALL_RED_TO_NS =>
                dir_leds    <= "0000";
                rgb_out     <= "100";  -- Merah
                state_code  <= "0101";

            when S_ALL_RED_TO_EMERG =>
                dir_leds    <= "0000";
                rgb_out     <= "101";  -- Ungu (All-Red menuju Emergency)
                state_code  <= "0110";

            when S_EMERG_GREEN =>
                rgb_out     <= "001";  -- Biru (Mode Emergency Aktif)
                state_code  <= "0111";
                case emerg_dir is
                    when "00" =>
                        light_north <= L_GREEN;
                        dir_leds    <= "0001"; -- LD0 (Utara)
                    when "01" =>
                        light_south <= L_GREEN;
                        dir_leds    <= "0010"; -- LD1 (Selatan)
                    when "10" =>
                        light_east  <= L_GREEN;
                        dir_leds    <= "0100"; -- LD2 (Timur)
                    when others =>
                        light_west  <= L_GREEN;
                        dir_leds    <= "1000"; -- LD3 (Barat)
                end case;

            when S_EMERG_YELLOW =>
                rgb_out     <= "110";  -- Kuning
                state_code  <= "1000";
                case emerg_dir is
                    when "00" =>
                        light_north <= L_YELLOW;
                        dir_leds    <= "0001";
                    when "01" =>
                        light_south <= L_YELLOW;
                        dir_leds    <= "0010";
                    when "10" =>
                        light_east  <= L_YELLOW;
                        dir_leds    <= "0100";
                    when others =>
                        light_west  <= L_YELLOW;
                        dir_leds    <= "1000";
                end case;

            when S_ALL_RED_FROM_EMERG =>
                dir_leds    <= "0000";
                rgb_out     <= "100";  -- Merah
                state_code  <= "1001";
        end case;
    end process;

    countdown_out <= timer;
end architecture Behavioral;