library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity density_rom is
    port (
        clk           : in  std_logic;
        density_sw    : in  std_logic_vector(3 downto 0); -- [3]=Barat, [2]=Timur, [1]=Selatan, [0]=Utara
        ns_green_time : out unsigned(7 downto 0);
        ew_green_time : out unsigned(7 downto 0)
    );
end entity density_rom;

architecture Behavioral of density_rom is
    -- Format 16-bit per alamat: [15:8] = EW green time, [7:0] = NS green time
    -- 0x05 = 5 detik, 0x08 = 8 detik, 0x0C = 12 detik
    type rom_type is array (0 to 15) of std_logic_vector(15 downto 0);
    constant TIMING_ROM : rom_type := (
        0  => x"0505", -- EW=00 (5s),  NS=00 (5s)
        1  => x"0508", -- EW=00 (5s),  NS=01 (8s)
        2  => x"0508", -- EW=00 (5s),  NS=10 (8s)
        3  => x"050C", -- EW=00 (5s),  NS=11 (12s)
        4  => x"0805", -- EW=01 (8s),  NS=00 (5s)
        5  => x"0808", -- EW=01 (8s),  NS=01 (8s)
        6  => x"0808", -- EW=01 (8s),  NS=10 (8s)
        7  => x"080C", -- EW=01 (8s),  NS=11 (12s)
        8  => x"0805", -- EW=10 (8s),  NS=00 (5s)
        9  => x"0808", -- EW=10 (8s),  NS=01 (8s)
        10 => x"0808", -- EW=10 (8s),  NS=10 (8s)
        11 => x"080C", -- EW=10 (8s),  NS=11 (12s)
        12 => x"0C05", -- EW=11 (12s), NS=00 (5s)
        13 => x"0C08", -- EW=11 (12s), NS=01 (8s)
        14 => x"0C08", -- EW=11 (12s), NS=10 (8s)
        15 => x"0C0C"  -- EW=11 (12s), NS=11 (12s)
    );

    signal rom_data : std_logic_vector(15 downto 0) := x"0505";
begin
    process(clk)
    begin
        if rising_edge(clk) then
            rom_data <= TIMING_ROM(to_integer(unsigned(density_sw)));
        end if;
    end process;

    ns_green_time <= unsigned(rom_data(7 downto 0));
    ew_green_time <= unsigned(rom_data(15 downto 8));
end architecture Behavioral;