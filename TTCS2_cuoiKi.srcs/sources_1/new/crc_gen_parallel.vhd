
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity crc_gen_parallel is
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        start    : in  std_logic;
        data_in  : in  std_logic_vector(31 downto 0);
        crc_out  : out std_logic_vector(7 downto 0);
        busy     : out std_logic;
        done     : out std_logic
    );
end crc_gen_parallel;

architecture rtl of crc_gen_parallel is

    signal data_reg : std_logic_vector(31 downto 0);
    signal busy_reg : std_logic;

begin

    busy <= busy_reg;

    process(clk)
        variable crc_temp : std_logic_vector(7 downto 0);
        variable fb       : std_logic;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                data_reg <= (others => '0');
                crc_out  <= (others => '0');
                busy_reg <= '0';
                done     <= '0';

            else
                done <= '0';

                if busy_reg = '0' then
                    if start = '1' then
                        -- Nap du lieu
                        data_reg <= data_in;
                        busy_reg <= '1';
                    end if;

                else
                    crc_temp := (others => '0');

                    -- Tinh CRC cho 32 bit
                    for i in 31 downto 0 loop
                        fb := crc_temp(7) xor data_reg(i);
                        crc_temp := crc_temp(6 downto 0) & '0';

                        if fb = '1' then
                            crc_temp := crc_temp xor x"07";
                        end if;
                    end loop;

                    -- Xuat ket qua
                    crc_out  <= crc_temp;
                    busy_reg <= '0';
                    done     <= '1';

                end if;
            end if;
        end if;
    end process;

end rtl;
