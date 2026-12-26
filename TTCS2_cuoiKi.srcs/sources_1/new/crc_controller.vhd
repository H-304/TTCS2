library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity crc_controller is
    Port (
        clk           : in  STD_LOGIC;
        rst           : in  STD_LOGIC;
        start         : in  STD_LOGIC;
        gen_done      : in  STD_LOGIC;
        checker_done  : in  STD_LOGIC;

        load_data     : out STD_LOGIC;
        gen_start     : out STD_LOGIC;
        inject_error  : out STD_LOGIC;
        checker_start : out STD_LOGIC;

        busy          : out STD_LOGIC;
        done          : out STD_LOGIC;
        state_out     : out STD_LOGIC_VECTOR(3 downto 0)
    );
end crc_controller;

architecture RTL of crc_controller is

    type state_type is (
        IDLE,
        LOAD,
        START_GENERATOR,
        WAIT_GENERATOR,
        INJECT,
        START_CHECKER,
        WAIT_CHECKER,
        FINISH
    );

    signal state : state_type;

begin

    -- Dieu khien chuyen trang thai
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state <= IDLE;
            else
                case state is

                    when IDLE =>
                        if start = '1' then
                            state <= LOAD;
                        end if;

                    when LOAD =>
                        state <= START_GENERATOR;

                    when START_GENERATOR =>
                        state <= WAIT_GENERATOR;

                    when WAIT_GENERATOR =>
                        if gen_done = '1' then
                            state <= INJECT;
                        end if;

                    when INJECT =>
                        state <= START_CHECKER;

                    when START_CHECKER =>
                        state <= WAIT_CHECKER;

                    when WAIT_CHECKER =>
                        if checker_done = '1' then
                            state <= FINISH;
                        end if;

                    when FINISH =>
                        state <= IDLE;

                end case;
            end if;
        end if;
    end process;

    -- Dieu khien tin hieu dau ra
    process(state)
    begin

        load_data     <= '0';
        gen_start     <= '0';
        inject_error  <= '0';
        checker_start <= '0';
        busy          <= '1';
        done          <= '0';
        state_out     <= "0000";

        case state is

            when IDLE =>
                busy      <= '0';
                state_out <= "0000";

            when LOAD =>
                load_data <= '1';
                state_out <= "0001";

            when START_GENERATOR =>
                gen_start <= '1';
                state_out <= "0010";

            when WAIT_GENERATOR =>
                state_out <= "0011";

            when INJECT =>
                inject_error <= '1';
                state_out    <= "0100";

            when START_CHECKER =>
                checker_start <= '1';
                state_out     <= "0101";

            when WAIT_CHECKER =>
                state_out <= "0110";

            when FINISH =>
                busy      <= '0';
                done      <= '1';
                state_out <= "0111";

        end case;
    end process;

end RTL;