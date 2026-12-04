
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_traffic_fsm is
end tb_traffic_fsm;

architecture Behavioral of tb_traffic_fsm is

    signal clk           : std_logic := '0';
    signal rst           : std_logic := '1';
    signal tick_1hz      : std_logic := '0';

    signal ns_green_time : unsigned(7 downto 0) := to_unsigned(5, 8);
    signal ew_green_time : unsigned(7 downto 0) := to_unsigned(8, 8);

    signal emerg_req     : std_logic := '0';
    signal emerg_dir     : std_logic_vector(1 downto 0) := "00";
    signal emerg_clear   : std_logic;

    signal light_north   : std_logic_vector(2 downto 0);
    signal light_south   : std_logic_vector(2 downto 0);
    signal light_east    : std_logic_vector(2 downto 0);
    signal light_west    : std_logic_vector(2 downto 0);

    signal dir_leds      : std_logic_vector(3 downto 0);
    signal rgb_out       : std_logic_vector(2 downto 0);
    signal countdown_out : unsigned(7 downto 0);
    signal state_code    : std_logic_vector(3 downto 0);

begin

    -- Device Under Test
    DUT : entity work.traffic_fsm
        port map (
            clk           => clk,
            rst           => rst,
            tick_1hz      => tick_1hz,
            ns_green_time => ns_green_time,
            ew_green_time => ew_green_time,
            emerg_req     => emerg_req,
            emerg_dir     => emerg_dir,
            emerg_clear   => emerg_clear,
            light_north   => light_north,
            light_south   => light_south,
            light_east    => light_east,
            light_west    => light_west,
            dir_leds      => dir_leds,
            rgb_out       => rgb_out,
            countdown_out => countdown_out,
            state_code    => state_code
        );

    -- Clock period 10 ns
    clk <= not clk after 5 ns;

    -- Simulasi tick 1 Hz dipercepat
    -- 100 ns mewakili 1 detik
    tick_process : process
    begin
        tick_1hz <= '0';
        wait for 90 ns;

        tick_1hz <= '1';
        wait for 10 ns;
    end process;

    -- Pengujian Safety Interlock
    safety_check : process
    begin
        wait until falling_edge(clk);

        assert not (
            (light_north = "001" or light_south = "001")
            and
            (light_east = "001" or light_west = "001")
        )
        report "ERROR: Lampu hijau bertabrakan!"
        severity failure;

        if state_code = "0111" then
            assert (
                (light_north = "001" and light_south = "100"
                 and light_east = "100" and light_west = "100")
                or
                (light_south = "001" and light_north = "100"
                 and light_east = "100" and light_west = "100")
                or
                (light_east = "001" and light_north = "100"
                 and light_south = "100" and light_west = "100")
                or
                (light_west = "001" and light_north = "100"
                 and light_south = "100" and light_east = "100")
            )
            report "ERROR: Emergency tidak eksklusif!"
            severity failure;
        end if;
    end process;

    -- Skenario pengujian
    stimulus : process
    begin

        -- TEST 1: Reset
        rst <= '1';
        wait for 20 ns;
        rst <= '0';

        -- TEST 2: Siklus normal
        wait for 3000 ns;

        -- TEST 3: Emergency arah Utara
        emerg_dir <= "00";
        emerg_req <= '1';

        wait until emerg_clear = '1';
        emerg_req <= '0';

        wait for 2000 ns;

        -- TEST 4: Emergency arah Timur
        emerg_dir <= "10";
        emerg_req <= '1';

        wait until emerg_clear = '1';
        emerg_req <= '0';

        wait for 2000 ns;

        -- TEST 5: Emergency arah Selatan
        emerg_dir <= "01";
        emerg_req <= '1';

        wait until emerg_clear = '1';
        emerg_req <= '0';

        wait for 2000 ns;

        -- TEST 6: Emergency arah Barat
        emerg_dir <= "11";
        emerg_req <= '1';

        wait until emerg_clear = '1';
        emerg_req <= '0';

        wait for 2000 ns;

        report "SEMUA SKENARIO SELESAI"
        severity note;

        wait;
    end process;

end Behavioral;
