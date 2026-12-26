
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity crc_checker_parallel is
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        start     : in  std_logic;
        frame_in  : in  std_logic_vector(39 downto 0);
        remainder : out std_logic_vector(7 downto 0);
        crc_ok    : out std_logic;
        crc_error : out std_logic;
        busy      : out std_logic;
        done      : out std_logic
    );
end crc_checker_parallel;

architecture rtl of crc_checker_parallel is

    signal frame_reg : std_logic_vector(39 downto 0);
    signal busy_reg  : std_logic;

begin

    busy <= busy_reg;

    process(clk)
        variable crc_temp : std_logic_vector(7 downto 0);
        variable fb       : std_logic;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                frame_reg <= (others => '0');
                remainder <= (others => '0');
                crc_ok    <= '0';
                crc_error <= '0';
                busy_reg  <= '0';
                done      <= '0';

            else
                done <= '0';

                if busy_reg = '0' then
                    if start = '1' then
                        -- Nap khung truyen
                        frame_reg <= frame_in;
                        busy_reg  <= '1';
                        crc_ok    <= '0';
                        crc_error <= '0';
                    end if;

                else
                    crc_temp := (others => '0');

                    -- Tinh CRC cho 40 bit
                    for i in 39 downto 0 loop
                        fb := crc_temp(7) xor frame_reg(i);
                        crc_temp := crc_temp(6 downto 0) & '0';

                        if fb = '1' then
                            crc_temp := crc_temp xor x"07";
                        end if;
                    end loop;

                    remainder <= crc_temp;

                    -- Kiem tra so du
                    if crc_temp = x"00" then
                        crc_ok    <= '1';
                        crc_error <= '0';
                    else
                        crc_ok    <= '0';
                        crc_error <= '1';
                    end if;

                    busy_reg <= '0';
                    done     <= '1';

                end if;
            end if;
        end if;
    end process;

end rtl;
