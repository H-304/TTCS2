library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity crc_checker_serial is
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
end crc_checker_serial;

architecture rtl of crc_checker_serial is

    signal frame_reg : std_logic_vector(39 downto 0);
    signal crc_reg   : std_logic_vector(7 downto 0);
    signal cnt       : integer range 0 to 39;
    signal busy_reg  : std_logic;

begin

    busy <= busy_reg;

    process(clk)
        variable fb  : std_logic;
        variable tmp : std_logic_vector(7 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                frame_reg <= (others => '0');
                crc_reg   <= (others => '0');
                remainder <= (others => '0');
                cnt       <= 0;
                crc_ok    <= '0';
                crc_error <= '0';
                busy_reg  <= '0';
                done      <= '0';

            else
                done <= '0';

                if busy_reg = '0' then
                    if start = '1' then
                        -- Nap khung du lieu
                        frame_reg <= frame_in;
                        crc_reg   <= (others => '0');
                        cnt       <= 0;
                        crc_ok    <= '0';
                        crc_error <= '0';
                        busy_reg  <= '1';
                    end if;

                else
                    -- Tinh CRC tung bit
                    fb := crc_reg(7) xor frame_reg(39);
                    tmp := crc_reg(6 downto 0) & '0';

                    if fb = '1' then
                        tmp := tmp xor x"07";
                    end if;

                    crc_reg <= tmp;
                    frame_reg <= frame_reg(38 downto 0) & '0';

                    -- Kiem tra da xu ly du 40 bit chua
                    if cnt = 39 then
                        remainder <= tmp;

                        -- Kiem tra so du
                        if tmp = x"00" then
                            crc_ok    <= '1';
                            crc_error <= '0';
                        else
                            crc_ok    <= '0';
                            crc_error <= '1';
                        end if;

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
