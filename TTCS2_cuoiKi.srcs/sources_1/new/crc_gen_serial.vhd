library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity crc_gen_serial is
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        start    : in  std_logic;
        data_in  : in  std_logic_vector(31 downto 0);
        crc_out  : out std_logic_vector(7 downto 0);
        busy     : out std_logic;
        done     : out std_logic
    );
end crc_gen_serial;

architecture rtl of crc_gen_serial is

    signal data_reg : std_logic_vector(31 downto 0);
    signal crc_reg  : std_logic_vector(7 downto 0);
    signal cnt      : integer range 0 to 31;
    signal busy_reg : std_logic;

begin

    busy <= busy_reg;

    process(clk)
        variable fb  : std_logic;
        variable tmp : std_logic_vector(7 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                data_reg <= (others => '0');
                crc_reg  <= (others => '0');
                crc_out  <= (others => '0');
                cnt      <= 0;
                busy_reg <= '0';
                done     <= '0';

            else
                done <= '0';

                if busy_reg = '0' then
                    if start = '1' then
                        -- Nap du lieu dau vao
                        data_reg <= data_in;
                        crc_reg  <= (others => '0');
                        cnt      <= 0;
                        busy_reg <= '1';
                    end if;

                else
                    -- Tinh CRC cho tung bit
                    fb := crc_reg(7) xor data_reg(31);
                    tmp := crc_reg(6 downto 0) & '0';

                    if fb = '1' then
                        tmp := tmp xor x"07";
                    end if;

                    crc_reg <= tmp;
                    data_reg <= data_reg(30 downto 0) & '0';

                    -- Kiem tra da xu ly du 32 bit chua
                    if cnt = 31 then
                        crc_out  <= tmp;
                        busy_reg <= '0';
                        done     <= '1';
                    else
                        cnt <= cnt + 1;
                    end if;

                end if;
            end if;
        end if;
    end process;

end rtl;
