library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity traffic_top is
    generic (
        CLK_FREQ_HZ : integer := 50_000_000 -- Sama dengan FCLK_CLK0 dari Zynq PS
    );
    port (
        clk        : in  std_logic;                     -- Dari Zynq PS FCLK
        rst_n      : in  std_logic;                     -- Dari Processor System Reset (active-low)
        sw         : in  std_logic_vector(3 downto 0);  -- SW0..SW3 onboard (kepadatan)
        btn        : in  std_logic_vector(3 downto 0);  -- BTN0..BTN3 onboard
        led        : out std_logic_vector(3 downto 0);  -- LD0..LD3 onboard (indikator arah)
        led6_r     : out std_logic;                     -- RGB LED LD6 Merah
        led6_g     : out std_logic;                     -- RGB LED LD6 Hijau
        led6_b     : out std_logic;                     -- RGB LED LD6 Biru
        status_out : out std_logic_vector(31 downto 0)  -- Ke AXI GPIO
    );
end entity traffic_top;

architecture Structural of traffic_top is
    signal sys_rst       : std_logic;
    signal tick_1hz      : std_logic;
    signal ns_green_time : unsigned(7 downto 0);
    signal ew_green_time : unsigned(7 downto 0);
    signal emerg_latched : std_logic;
    signal emerg_dir     : std_logic_vector(1 downto 0);
    signal emerg_clear   : std_logic;

    signal light_north : std_logic_vector(2 downto 0);
    signal light_south : std_logic_vector(2 downto 0);
    signal light_east  : std_logic_vector(2 downto 0);
    signal light_west  : std_logic_vector(2 downto 0);
    signal rgb_out     : std_logic_vector(2 downto 0);
    signal countdown_u : unsigned(7 downto 0);
    signal state_code  : std_logic_vector(3 downto 0);
begin
    -- Dataflow: reset gabungan PS (active-low) dan BTN3 (active-high)
    sys_rst <= (not rst_n) or btn(3);

    u_clk_div : entity work.clock_divider
        generic map (CLK_FREQ_HZ => CLK_FREQ_HZ)
        port map (
            clk      => clk,
            rst      => sys_rst,
            tick_1hz => tick_1hz
        );

    u_rom : entity work.density_rom
        port map (
            clk           => clk,
            density_sw    => sw,
            ns_green_time => ns_green_time,
            ew_green_time => ew_green_time
        );

    u_emerg : entity work.emergency_handler
        port map (
            clk           => clk,
            rst           => sys_rst,
            btn_emerg_req => btn(0),
            btn_dir_sel   => btn(2 downto 1),
            clear_req     => emerg_clear,
            emerg_latched => emerg_latched,
            emerg_dir     => emerg_dir
        );

    u_fsm : entity work.traffic_fsm
        port map (
            clk           => clk,
            rst           => sys_rst,
            tick_1hz      => tick_1hz,
            ns_green_time => ns_green_time,
            ew_green_time => ew_green_time,
            emerg_req     => emerg_latched,
            emerg_dir     => emerg_dir,
            emerg_clear   => emerg_clear,
            light_north   => light_north,
            light_south   => light_south,
            light_east    => light_east,
            light_west    => light_west,
            dir_leds      => led,
            rgb_out       => rgb_out,
            countdown_out => countdown_u,
            state_code    => state_code
        );

    led6_r <= rgb_out(2);
    led6_g <= rgb_out(1);
    led6_b <= rgb_out(0);

    -- Paket status 32-bit untuk dibaca Zynq PS via AXI GPIO
    status_out(2 downto 0)   <= light_north;
    status_out(5 downto 3)   <= light_south;
    status_out(8 downto 6)   <= light_east;
    status_out(11 downto 9)  <= light_west;
    status_out(19 downto 12) <= std_logic_vector(countdown_u);
    status_out(23 downto 20) <= state_code;
    status_out(24)           <= emerg_latched;
    status_out(26 downto 25) <= emerg_dir;
    status_out(30 downto 27) <= sw;
    status_out(31)           <= '0';
end architecture Structural;
