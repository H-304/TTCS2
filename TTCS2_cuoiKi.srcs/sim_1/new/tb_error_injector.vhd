library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_error_injector is
end tb_error_injector;

architecture sim of tb_error_injector is

    signal frame_in   : std_logic_vector(39 downto 0)
                        := x"123456781C";
    signal error_mode : std_logic_vector(1 downto 0)
                        := "00";
    signal error_pos1 : std_logic_vector(5 downto 0)
                        := (others => '0');
    signal error_pos2 : std_logic_vector(5 downto 0)
                        := (others => '0');
    signal frame_out  : std_logic_vector(39 downto 0);

begin

    DUT: entity work.error_injector
        port map (
            frame_in   => frame_in,
            error_mode => error_mode,
            error_pos1 => error_pos1,
            error_pos2 => error_pos2,
            frame_out  => frame_out
        );

    process

        variable expected : std_logic_vector(39 downto 0);

    begin

        -- Test 1: Khong tao loi
        error_mode <= "00";
        wait for 20 ns;

        assert frame_out = x"123456781C"
            report "FAIL: Khong tao loi"
            severity failure;

        report "PASS: Khong tao loi" severity note;

        -- Test 2: Loi 1 bit data
        error_mode <= "01";
        error_pos1 <= std_logic_vector(to_unsigned(0, 6));
        wait for 20 ns;

        assert frame_out = x"123456791C"
            report "FAIL: Loi 1 bit data"
            severity failure;

        report "PASS: Loi 1 bit data" severity note;

        -- Test 3: Loi 1 bit CRC
        error_mode <= "10";
        error_pos1 <= std_logic_vector(to_unsigned(0, 6));
        wait for 20 ns;

        assert frame_out = x"123456781D"
            report "FAIL: Loi 1 bit CRC"
            severity failure;

        report "PASS: Loi 1 bit CRC" severity note;

        -- Test 4: Loi 2 bit data
        error_mode <= "11";
        error_pos1 <= std_logic_vector(to_unsigned(0, 6));
        error_pos2 <= std_logic_vector(to_unsigned(1, 6));
        wait for 20 ns;

        assert frame_out = x"1234567B1C"
            report "FAIL: Loi 2 bit data"
            severity failure;

        report "PASS: Loi 2 bit data" severity note;

        -- Test 5: Kiem tra 32 vi tri bit data
        error_mode <= "01";

        for i in 0 to 31 loop

            error_pos1 <= std_logic_vector(to_unsigned(i, 6));

            expected := x"123456781C";
            expected(i + 8) := not expected(i + 8);

            wait for 20 ns;

            assert frame_out = expected
                report "FAIL: Vi tri bit data "
                       & integer'image(i)
                severity failure;

        end loop;

        report "PASS: Tao loi tai 32/32 vi tri data"
            severity note;

        -- Test 6: Kiem tra 8 vi tri bit CRC
        error_mode <= "10";

        for i in 0 to 7 loop

            error_pos1 <= std_logic_vector(to_unsigned(i, 6));

            expected := x"123456781C";
            expected(i) := not expected(i);

            wait for 20 ns;

            assert frame_out = expected
                report "FAIL: Vi tri bit CRC "
                       & integer'image(i)
                severity failure;

        end loop;

        report "PASS: Tao loi tai 8/8 vi tri CRC"
            severity note;

        -- Test 7: Vi tri data khong hop le
        error_mode <= "01";
        error_pos1 <= std_logic_vector(to_unsigned(32, 6));
        wait for 20 ns;

        assert frame_out = x"123456781C"
            report "FAIL: Vi tri data khong hop le"
            severity failure;

        report "PASS: Vi tri data khong hop le"
            severity note;

        -- Test 8: Vi tri CRC khong hop le
        error_mode <= "10";
        error_pos1 <= std_logic_vector(to_unsigned(8, 6));
        wait for 20 ns;

        assert frame_out = x"123456781C"
            report "FAIL: Vi tri CRC khong hop le"
            severity failure;

        report "PASS: Vi tri CRC khong hop le"
            severity note;

        -- Test 9: Hai vi tri trung nhau
        error_mode <= "11";
        error_pos1 <= std_logic_vector(to_unsigned(5, 6));
        error_pos2 <= std_logic_vector(to_unsigned(5, 6));
        wait for 20 ns;

        assert frame_out = x"123456781C"
            report "FAIL: Hai vi tri trung nhau"
            severity failure;

        report "PASS: Hai vi tri trung nhau"
            severity note;

        -- Test 10: Hai bit co vi tri khong hop le
        error_mode <= "11";
        error_pos1 <= std_logic_vector(to_unsigned(0, 6));
        error_pos2 <= std_logic_vector(to_unsigned(32, 6));
        wait for 20 ns;

        assert frame_out = x"123456781C"
            report "FAIL: Vi tri loi kep khong hop le"
            severity failure;

        report "PASS: Vi tri loi kep khong hop le"
            severity note;

        -- Test 11: Thay doi frame dau vao
        frame_in <= x"FFFFFFFFDE";
        error_mode <= "00";
        wait for 20 ns;

        assert frame_out = x"FFFFFFFFDE"
            report "FAIL: Thay doi frame dau vao"
            severity failure;

        report "PASS: Thay doi frame dau vao"
            severity note;

        report "===== ALL TESTS PASSED ====="
            severity note;

        wait;

    end process;

end sim;