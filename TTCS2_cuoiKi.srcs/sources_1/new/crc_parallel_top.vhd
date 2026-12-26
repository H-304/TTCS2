library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity crc_parallel_top is
    Port (
        clk         : in  STD_LOGIC;
        rst         : in  STD_LOGIC;
        start       : in  STD_LOGIC;
        data_in     : in  STD_LOGIC_VECTOR(31 downto 0);
        error_mode  : in  STD_LOGIC_VECTOR(1 downto 0);
        error_pos1  : in  STD_LOGIC_VECTOR(5 downto 0);
        error_pos2  : in  STD_LOGIC_VECTOR(5 downto 0);

        crc_tx      : out STD_LOGIC_VECTOR(7 downto 0);
        frame_tx    : out STD_LOGIC_VECTOR(39 downto 0);
        frame_rx    : out STD_LOGIC_VECTOR(39 downto 0);
        remainder   : out STD_LOGIC_VECTOR(7 downto 0);

        crc_ok      : out STD_LOGIC;
        crc_error   : out STD_LOGIC;
        busy        : out STD_LOGIC;
        done        : out STD_LOGIC;

        state_out   : out STD_LOGIC_VECTOR(3 downto 0);
        cycle_count : out STD_LOGIC_VECTOR(15 downto 0)
    );
end crc_parallel_top;

architecture RTL of crc_parallel_top is

    -- Tin hieu dieu khien
    signal load_data_s     : STD_LOGIC;
    signal gen_start_s     : STD_LOGIC;
    signal gen_done_s      : STD_LOGIC;
    signal inject_error_s  : STD_LOGIC;
    signal checker_start_s : STD_LOGIC;
    signal checker_done_s  : STD_LOGIC;
    signal busy_s          : STD_LOGIC;
    signal done_s          : STD_LOGIC;

    -- Thanh ghi du lieu dau vao
    signal data_reg        : STD_LOGIC_VECTOR(31 downto 0);
    signal error_mode_reg  : STD_LOGIC_VECTOR(1 downto 0);
    signal error_pos1_reg  : STD_LOGIC_VECTOR(5 downto 0);
    signal error_pos2_reg  : STD_LOGIC_VECTOR(5 downto 0);

    -- Tin hieu CRC Generator
    signal crc_gen_s       : STD_LOGIC_VECTOR(7 downto 0);
    signal frame_tx_s      : STD_LOGIC_VECTOR(39 downto 0);

    -- Tin hieu Error Injector
    signal frame_error_s   : STD_LOGIC_VECTOR(39 downto 0);
    signal frame_tx_reg    : STD_LOGIC_VECTOR(39 downto 0);
    signal frame_rx_reg    : STD_LOGIC_VECTOR(39 downto 0);
    signal crc_tx_reg      : STD_LOGIC_VECTOR(7 downto 0);

    -- Tin hieu CRC Checker
    signal remainder_s     : STD_LOGIC_VECTOR(7 downto 0);
    signal crc_ok_s        : STD_LOGIC;
    signal crc_error_s     : STD_LOGIC;

    -- Thanh ghi ket qua
    signal remainder_reg   : STD_LOGIC_VECTOR(7 downto 0);
    signal crc_ok_reg      : STD_LOGIC;
    signal crc_error_reg   : STD_LOGIC;

    -- Bo dem chu ky clock
    signal cycle_counter  : unsigned(15 downto 0);

begin

    -- Khoi dieu khien FSM
    U_CONTROLLER: entity work.crc_controller
        port map (
            clk           => clk,
            rst           => rst,
            start         => start,
            gen_done      => gen_done_s,
            checker_done  => checker_done_s,
            load_data     => load_data_s,
            gen_start     => gen_start_s,
            inject_error  => inject_error_s,
            checker_start => checker_start_s,
            busy          => busy_s,
            done          => done_s,
            state_out     => state_out
        );

    -- Khoi CRC Generator Parallel
    U_GENERATOR: entity work.crc_gen_parallel
        port map (
            clk      => clk,
            rst      => rst,
            start    => gen_start_s,
            data_in  => data_reg,
            crc_out  => crc_gen_s,
            busy     => open,
            done     => gen_done_s
        );

    -- Ghep du lieu 32 bit va CRC 8 bit
    frame_tx_s <= data_reg & crc_gen_s;

    -- Khoi tao loi
    U_ERROR_INJECTOR: entity work.error_injector
        port map (
            frame_in   => frame_tx_s,
            error_mode => error_mode_reg,
            error_pos1 => error_pos1_reg,
            error_pos2 => error_pos2_reg,
            frame_out  => frame_error_s
        );

    -- Khoi CRC Checker Parallel
    U_CHECKER: entity work.crc_checker_parallel
        port map (
            clk       => clk,
            rst       => rst,
            start     => checker_start_s,
            frame_in  => frame_rx_reg,
            remainder => remainder_s,
            crc_ok    => crc_ok_s,
            crc_error => crc_error_s,
            busy      => open,
            done      => checker_done_s
        );

    -- Luu du lieu va che do tao loi
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                data_reg       <= (others => '0');
                error_mode_reg <= (others => '0');
                error_pos1_reg <= (others => '0');
                error_pos2_reg <= (others => '0');

            elsif load_data_s = '1' then
                data_reg       <= data_in;
                error_mode_reg <= error_mode;
                error_pos1_reg <= error_pos1;
                error_pos2_reg <= error_pos2;
            end if;
        end if;
    end process;

    -- Luu CRC va khung truyen
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                crc_tx_reg   <= (others => '0');
                frame_tx_reg <= (others => '0');
                frame_rx_reg <= (others => '0');

            elsif inject_error_s = '1' then
                crc_tx_reg   <= crc_gen_s;
                frame_tx_reg <= frame_tx_s;
                frame_rx_reg <= frame_error_s;
            end if;
        end if;
    end process;

    -- Luu ket qua kiem tra CRC
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                remainder_reg <= (others => '0');
                crc_ok_reg    <= '0';
                crc_error_reg <= '0';

            elsif load_data_s = '1' then
                remainder_reg <= (others => '0');
                crc_ok_reg    <= '0';
                crc_error_reg <= '0';

            elsif checker_done_s = '1' then
                remainder_reg <= remainder_s;
                crc_ok_reg    <= crc_ok_s;
                crc_error_reg <= crc_error_s;
            end if;
        end if;
    end process;

    -- Dem so chu ky xu ly cua he thong
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                cycle_counter <= (others => '0');

            elsif load_data_s = '1' then
                cycle_counter <= to_unsigned(1, 16);

            elsif busy_s = '1' then
                cycle_counter <= cycle_counter + 1;
            end if;
        end if;
    end process;

    -- Gan tin hieu dau ra
    crc_tx      <= crc_tx_reg;
    frame_tx    <= frame_tx_reg;
    frame_rx    <= frame_rx_reg;
    remainder   <= remainder_reg;

    crc_ok      <= crc_ok_reg;
    crc_error   <= crc_error_reg;
    busy        <= busy_s;
    done        <= done_s;

    cycle_count <= std_logic_vector(cycle_counter);

end RTL;