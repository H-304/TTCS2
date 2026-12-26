library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity error_injector is
    port (
        frame_in    : in  std_logic_vector(39 downto 0);
        error_mode  : in  std_logic_vector(1 downto 0);
        error_pos1  : in  std_logic_vector(5 downto 0);
        error_pos2  : in  std_logic_vector(5 downto 0);
        frame_out   : out std_logic_vector(39 downto 0)
    );
end error_injector;

architecture rtl of error_injector is
begin

    process(frame_in, error_mode, error_pos1, error_pos2)
        variable temp : std_logic_vector(39 downto 0);
        variable pos1 : integer range 0 to 63;
        variable pos2 : integer range 0 to 63;
    begin
        temp := frame_in;

        pos1 := to_integer(unsigned(error_pos1));
        pos2 := to_integer(unsigned(error_pos2));

        case error_mode is

            -- Khong tao loi
            when "00" =>
                null;

            -- Tao loi 1 bit data
            when "01" =>
                if pos1 < 32 then
                    temp(pos1 + 8) := not temp(pos1 + 8);
                end if;

            -- Tao loi 1 bit CRC
            when "10" =>
                if pos1 < 8 then
                    temp(pos1) := not temp(pos1);
                end if;

            -- Tao loi 2 bit data
            when "11" =>
                if pos1 < 32 and pos2 < 32
                    and pos1 /= pos2 then

                    temp(pos1 + 8) := not temp(pos1 + 8);
                    temp(pos2 + 8) := not temp(pos2 + 8);

                end if;

            when others =>
                null;

        end case;

        frame_out <= temp;

    end process;

end rtl;