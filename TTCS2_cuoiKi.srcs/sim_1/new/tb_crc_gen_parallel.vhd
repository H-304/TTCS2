
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_crc_gen_parallel is
end tb_crc_gen_parallel;

architecture sim of tb_crc_gen_parallel is

    signal clk      : std_logic := '0';
    signal rst      : std_logic := '1';
    signal start    : std_logic := '0';
    signal data_in  : std_logic_vector(31 downto 0) := (others => '0');
    signal crc_out  : std_logic_vector(7 downto 0);
    signal busy     : std_logic;
    signal done     : std_logic;

    signal stop_clk : boolean := false;
    constant T      : time := 10 ns;

begin

    uut: entity work.crc_gen_parallel
        port map (
            clk     => clk,
            rst     => rst,
            start   => start,
            data_in => data_in,
            crc_out => crc_out,
            busy    => busy,
            done    => done
        );

    process
    begin
        while not stop_clk loop
            clk <= '0';
            wait for T/2;
            clk <= '1';
            wait for T/2;
        end loop;
        wait;
    end process;

    process

        procedure check_crc(
            data_test : std_logic_vector(31 downto 0);
            crc_test  : std_logic_vector(7 downto 0)
        ) is
        begin
            wait until falling_edge(clk);

            data_in <= data_test;
            start <= '1';

            wait until rising_edge(clk);
            wait for 1 ns;

            assert busy = '1' and done = '0'
                report "FAIL: Nap du lieu"
                severity failure;

            wait until falling_edge(clk);
            start <= '0';

            wait until rising_edge(clk);
            wait for 1 ns;

            assert crc_out = crc_test
                report "FAIL: Sai gia tri CRC"
                severity failure;

            assert done = '1' and busy = '0'
                report "FAIL: Sai thoi gian xu ly"
                severity failure;

            wait until rising_edge(clk);
            wait for 1 ns;

            assert done = '0'
                report "FAIL: Tin hieu done"
                severity failure;

            report "PASS: CRC va thoi gian xu ly dung"
                severity note;

        end procedure;

    begin

        -- Test reset
        rst <= '1';
        wait for 20 ns;

        assert crc_out = x"00" and busy = '0' and done = '0'
            report "FAIL: Reset"
            severity failure;

        report "PASS: Reset" severity note;

        rst <= '0';

        -- Test cac gia tri du lieu
        check_crc(x"12345678", x"1C");
        check_crc(x"00000000", x"00");
        check_crc(x"FFFFFFFF", x"DE");
        check_crc(x"AAAAAAAA", x"69");
        check_crc(x"55555555", x"B7");
        check_crc(x"00000001", x"07");
        check_crc(x"80000000", x"31");

        -- Test start khi busy
        wait until falling_edge(clk);
        data_in <= x"12345678";
        start <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert busy = '1'
            report "FAIL: Busy"
            severity failure;

        wait until falling_edge(clk);
        data_in <= x"FFFFFFFF";

        wait until rising_edge(clk);
        wait for 1 ns;

        assert crc_out = x"1C" and done = '1' and busy = '0'
            report "FAIL: Start khi busy"
            severity failure;

        wait until falling_edge(clk);
        start <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert busy = '0' and done = '0'
            report "FAIL: Trang thai sau khi busy"
            severity failure;

        report "PASS: Start khi busy" severity note;

        -- Test reset khi busy
        wait until falling_edge(clk);
        data_in <= x"FFFFFFFF";
        start <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert busy = '1'
            report "FAIL: Nap du lieu truoc reset"
            severity failure;

        wait until falling_edge(clk);
        start <= '0';
        rst <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert crc_out = x"00" and busy = '0' and done = '0'
            report "FAIL: Reset khi busy"
            severity failure;

        report "PASS: Reset khi busy" severity note;

        wait until falling_edge(clk);
        rst <= '0';

        -- Test hoat dong lai sau reset
        check_crc(x"12345678", x"1C");

        report "===== ALL TESTS PASSED ====="
            severity note;

        stop_clk <= true;
        wait;

    end process;

end sim;
