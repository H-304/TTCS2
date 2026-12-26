library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity crc_demo_top is
    Port (
        clk : in STD_LOGIC
    );
end crc_demo_top;

architecture RTL of crc_demo_top is

    -- Tin hieu dieu khien tu VIO
    signal rst         : STD_LOGIC_VECTOR(0 downto 0);
    signal start_vio   : STD_LOGIC_VECTOR(0 downto 0);
    signal data_in     : STD_LOGIC_VECTOR(31 downto 0);
    signal error_mode  : STD_LOGIC_VECTOR(1 downto 0);
    signal error_pos1  : STD_LOGIC_VECTOR(5 downto 0);
    signal error_pos2  : STD_LOGIC_VECTOR(5 downto 0);

    -- Tao xung start trong mot chu ky clock
    signal start_d     : STD_LOGIC := '0';
    signal start_pulse : STD_LOGIC;

    -- Tin hieu CRC Serial
    signal serial_crc_tx      : STD_LOGIC_VECTOR(7 downto 0);
    signal serial_frame_tx    : STD_LOGIC_VECTOR(39 downto 0);
    signal serial_frame_rx    : STD_LOGIC_VECTOR(39 downto 0);
    signal serial_remainder   : STD_LOGIC_VECTOR(7 downto 0);
    signal serial_crc_ok      : STD_LOGIC;
    signal serial_crc_error   : STD_LOGIC;
    signal serial_busy        : STD_LOGIC;
    signal serial_done        : STD_LOGIC;
    signal serial_state       : STD_LOGIC_VECTOR(3 downto 0);
    signal serial_cycle_count : STD_LOGIC_VECTOR(15 downto 0);

    -- Tin hieu CRC Parallel
    signal parallel_crc_tx      : STD_LOGIC_VECTOR(7 downto 0);
    signal parallel_frame_tx    : STD_LOGIC_VECTOR(39 downto 0);
    signal parallel_frame_rx    : STD_LOGIC_VECTOR(39 downto 0);
    signal parallel_remainder   : STD_LOGIC_VECTOR(7 downto 0);
    signal parallel_crc_ok      : STD_LOGIC;
    signal parallel_crc_error   : STD_LOGIC;
    signal parallel_busy        : STD_LOGIC;
    signal parallel_done        : STD_LOGIC;
    signal parallel_state       : STD_LOGIC_VECTOR(3 downto 0);
    signal parallel_cycle_count : STD_LOGIC_VECTOR(15 downto 0);

    -- Tin hieu so sanh ket qua
    signal result_match : STD_LOGIC;

    -- Luu trang thai hoan thanh de quan sat bang VIO
    signal serial_done_latched   : STD_LOGIC := '0';
    signal parallel_done_latched : STD_LOGIC := '0';

begin

    -- Phat hien canh len cua start
    process(clk)
    begin
        if rising_edge(clk) then
            start_d <= start_vio(0);
        end if;
    end process;

    start_pulse <= start_vio(0) and not start_d
                   and not rst(0)
                   and not serial_busy
                   and not parallel_busy;

    -- Khoi CRC Serial
    U_SERIAL : entity work.crc_serial_top
        port map (
            clk         => clk,
            rst         => rst(0),
            start       => start_pulse,
            data_in     => data_in,
            error_mode  => error_mode,
            error_pos1  => error_pos1,
            error_pos2  => error_pos2,

            crc_tx      => serial_crc_tx,
            frame_tx    => serial_frame_tx,
            frame_rx    => serial_frame_rx,
            remainder   => serial_remainder,

            crc_ok      => serial_crc_ok,
            crc_error   => serial_crc_error,
            busy        => serial_busy,
            done        => serial_done,

            state_out   => serial_state,
            cycle_count => serial_cycle_count
        );

    -- Khoi CRC Parallel
    U_PARALLEL : entity work.crc_parallel_top
        port map (
            clk         => clk,
            rst         => rst(0),
            start       => start_pulse,
            data_in     => data_in,
            error_mode  => error_mode,
            error_pos1  => error_pos1,
            error_pos2  => error_pos2,

            crc_tx      => parallel_crc_tx,
            frame_tx    => parallel_frame_tx,
            frame_rx    => parallel_frame_rx,
            remainder   => parallel_remainder,

            crc_ok      => parallel_crc_ok,
            crc_error   => parallel_crc_error,
            busy        => parallel_busy,
            done        => parallel_done,

            state_out   => parallel_state,
            cycle_count => parallel_cycle_count
        );

    -- Luu trang thai done cua hai kien truc
    process(clk)
    begin
        if rising_edge(clk) then
            if rst(0) = '1' or start_pulse = '1' then
                serial_done_latched   <= '0';
                parallel_done_latched <= '0';
            else
                if serial_done = '1' then
                    serial_done_latched <= '1';
                end if;

                if parallel_done = '1' then
                    parallel_done_latched <= '1';
                end if;
            end if;
        end if;
    end process;

    -- So sanh ket qua cua hai kien truc
    result_match <= '1' when
        serial_done_latched = '1' and
        parallel_done_latched = '1' and
        serial_crc_tx = parallel_crc_tx and
        serial_frame_tx = parallel_frame_tx and
        serial_frame_rx = parallel_frame_rx and
        serial_remainder = parallel_remainder and
        serial_crc_ok = parallel_crc_ok and
        serial_crc_error = parallel_crc_error
        else '0';

    -- Khoi VIO
    U_VIO : entity work.vio_crc
        port map (
            clk => clk,

            probe_out0 => rst,
            probe_out1 => start_vio,
            probe_out2 => data_in,
            probe_out3 => error_mode,
            probe_out4 => error_pos1,
            probe_out5 => error_pos2,

            probe_in0    => serial_crc_tx,
            probe_in1    => serial_frame_tx,
            probe_in2    => serial_frame_rx,
            probe_in3    => serial_remainder,
            probe_in4(0) => serial_crc_ok,
            probe_in5(0) => serial_crc_error,
            probe_in6(0) => serial_busy,
            probe_in7(0) => serial_done_latched,
            probe_in8    => serial_cycle_count,

            probe_in9     => parallel_crc_tx,
            probe_in10    => parallel_frame_tx,
            probe_in11    => parallel_frame_rx,
            probe_in12    => parallel_remainder,
            probe_in13(0) => parallel_crc_ok,
            probe_in14(0) => parallel_crc_error,
            probe_in15(0) => parallel_busy,
            probe_in16(0) => parallel_done_latched,
            probe_in17    => parallel_cycle_count,

            probe_in18(0) => result_match
        );

    -- Khoi ILA
    U_ILA : entity work.ila_crc
        port map (
            clk => clk,

            probe0     => rst,
            probe1(0)  => start_pulse,
            probe2     => data_in,
            probe3     => error_mode,
            probe4     => error_pos1,
            probe5     => error_pos2,

            probe6(0)  => serial_busy,
            probe7(0)  => serial_done,
            probe8     => serial_state,
            probe9(0)  => serial_crc_ok,
            probe10(0) => serial_crc_error,
            probe11    => serial_cycle_count,

            probe12(0) => parallel_busy,
            probe13(0) => parallel_done,
            probe14    => parallel_state,
            probe15(0) => parallel_crc_ok,
            probe16(0) => parallel_crc_error,
            probe17    => parallel_cycle_count
        );

end RTL;