library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity clock_divider is
    generic (
        CLK_FREQ_HZ : integer := 50_000_000 -- Ubah ke 100_000_000 jika FCLK_CLK0 = 100 MHz
    );
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        tick_1hz : out std_logic
    );
end entity clock_divider;

architecture Behavioral of clock_divider is
    signal counter : unsigned(27 downto 0) := (others => '0');
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                counter  <= (others => '0');
                tick_1hz <= '0';
            elsif counter = to_unsigned(CLK_FREQ_HZ - 1, counter'length) then
                counter  <= (others => '0');
                tick_1hz <= '1';
            else
                counter  <= counter + 1;
                tick_1hz <= '0';
            end if;
        end if;
    end process;
end architecture Behavioral;