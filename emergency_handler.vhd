library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity emergency_handler is
    port (
        clk           : in  std_logic;
        rst           : in  std_logic;
        btn_emerg_req : in  std_logic;                    -- BTN0
        btn_dir_sel   : in  std_logic_vector(1 downto 0); -- BTN2 & BTN1
        clear_req     : in  std_logic;                    -- Dari FSM setelah emergency selesai
        emerg_latched : out std_logic;
        emerg_dir     : out std_logic_vector(1 downto 0)
    );
end entity emergency_handler;

architecture Behavioral of emergency_handler is
    signal req_reg : std_logic := '0';
    signal dir_reg : std_logic_vector(1 downto 0) := "00";
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                req_reg <= '0';
                dir_reg <= "00";
            elsif btn_emerg_req = '1' then
                req_reg <= '1';
                dir_reg <= btn_dir_sel;
            elsif clear_req = '1' then
                req_reg <= '0';
            end if;
        end if;
    end process;

    emerg_latched <= req_reg;
    emerg_dir     <= dir_reg;
end architecture Behavioral;