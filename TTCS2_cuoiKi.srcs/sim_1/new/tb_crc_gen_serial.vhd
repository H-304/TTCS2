
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_crc_gen_serial is
end tb_crc_gen_serial;

architecture sim of tb_crc_gen_serial is

    signal clk     : std_logic := '0';
    signal rst     : std_logic := '0';
    signal start   : std_logic := '0';
    signal data_in : std_logic_vector(31 downto 0) := (others => '0');
    signal crc_out : std_logic_vector(7 downto 0);
    signal busy    : std_logic;
    signal done    : std_logic;

    constant T : time := 10 ns;
    signal stop_clk : boolean := false;

begin

    uut: entity work.crc_gen_serial
        port map (
            clk     => clk,
            rst     => rst,
            start   => start,
            data_in => data_in,
            crc_out => crc_out,
            busy    => busy,
            done    => done
        );

    -- Tao clock 100 MHz
    clk <= not clk after T/2 when not stop_clk else '0';

    process

        procedure check(
            data : std_logic_vector(31 downto 0);
            crc  : std_logic_vector(7 downto 0)
        ) is
        begin
            wait until falling_edge(clk);
            data_in <= data;
            start <= '1';

            wait until rising_edge(clk);
            wait for 1 ns;

            assert busy = '1' and done = '0'
                report "FAIL: Tin hieu busy hoac done sai"
                severity failure;

            wait until falling_edge(clk);
            start <= '0';

            -- Kiem tra 31 chu ky dau
            for i in 1 to 31 loop
                wait until rising_edge(clk);
                wait for 1 ns;

                assert busy = '1' and done = '0'
                    report "FAIL: Ket thuc qua som"
                    severity failure;
            end loop;

            -- Kiem tra chu ky thu 32
            wait until rising_edge(clk);
            wait for 1 ns;

            assert done = '1' and busy = '0'
                report "FAIL: Sai so chu ky xu ly"
                severity failure;

            assert crc_out = crc
                report "FAIL: Ket qua CRC sai"
                severity failure;

            -- Kiem tra done chi keo dai 1 clock
            wait until rising_edge(clk);
            wait for 1 ns;

            assert done = '0'
                report "FAIL: Tin hieu done sai"
                severity failure;

            report "PASS: CRC va thoi gian xu ly dung"
                severity note;

        end procedure;

    begin

        -- Test reset
        rst <= '1';
        wait for 2*T;

        assert crc_out = x"00" and busy = '0' and done = '0'
            report "FAIL: Reset sai"
            severity failure;

        rst <= '0';
        report "PASS: Reset" severity note;

        -- Test cac gia tri du lieu
        check(x"12345678", x"1C");
        check(x"00000000", x"00");
        check(x"FFFFFFFF", x"DE");
        check(x"AAAAAAAA", x"69");
        check(x"55555555", x"B7");
        check(x"00000001", x"07");
        check(x"80000000", x"31");

        -- Test start khi dang busy
        wait until falling_edge(clk);
        data_in <= x"12345678";
        start <= '1';

        wait until falling_edge(clk);
        start <= '0';

        wait for 5*T;

        data_in <= x"FFFFFFFF";
        start <= '1';

        wait until falling_edge(clk);
        start <= '0';

        wait until done = '1' for 40*T;
        wait for 1 ns;

        assert done = '1' and crc_out = x"1C"
            report "FAIL: Start khi busy"
            severity failure;

        report "PASS: Start khi busy" severity note;

        -- Test reset khi dang xu ly
        wait until falling_edge(clk);
        data_in <= x"FFFFFFFF";
        start <= '1';

        wait until falling_edge(clk);
        start <= '0';

        wait for 5*T;

        rst <= '1';
        wait until rising_edge(clk);
        wait for 1 ns;

        assert busy = '0' and done = '0' and crc_out = x"00"
            report "FAIL: Reset khi busy"
            severity failure;

        rst <= '0';

        report "PASS: Reset khi busy" severity note;

        -- Test hoat dong lai sau reset
        check(x"12345678", x"1C");

        report "===== ALL TESTS PASSED =====" severity note;

        stop_clk <= true;
        wait;

    end process;

end sim;
