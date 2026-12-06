-----------------------------------------------------------------------
--  Inputs:
--		RESET			Main Reset Controller
--		SYS_CLK		100MHz onboard system clock
--		AD2_SDA		PmodAD2 I2C interface In/Out data line
--		AD2_SCL		PmodAD2 I2C interface In/Out clock line
--
--  Outputs:
--		DA1_SYNC		PmodDA1 select line (labeled SYNC on the PCB)
--		DA1_SCLK		PmodDA1 select data clock line. 
--		DA1_SD0		PmodDA1 serial data channel 0
--		DA1_SD1		PmodDA1 serial data channel 1
--		DCH0			The output of the PmodAD2, tied to an output so that the optomizer
--							doesn't remove it.
--		CHIP_EXT		Trigger signal for Chipscope to sample.
--
------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use ieee.numeric_std.all;

Library UNISIM;
use UNISIM.vcomponents.all;

entity ADC_toplevel is
    Port ( CPU_RESETN : in	  STD_LOGIC;
           SYS_CLK    : in	  STD_LOGIC;
           AD2_SCL    : inout STD_LOGIC;
           AD2_SDA    : inout STD_LOGIC;
           LED        : inout	  STD_LOGIC_VECTOR(15 downto 0);
           SCL_ALT_IN : inout STD_LOGIC;
           SDA_ALT_IN : inout STD_LOGIC;
           TX         : out std_logic);
end ADC_toplevel;

architecture Structural of ADC_toplevel is

    signal reset_pol_swap : std_logic;
    type output_Character_array is array (0 to 16) of std_logic_vector(7 downto 0);

    
    signal out_string : output_Character_array := (x"1b",     --<ESC>
                                                   x"5b",     --"["
                                                   x"30",     --"0"
                                                   x"6a",     --"j"
                                                   x"20",     --" "
                                                   x"54",     --"T"
                                                   x"65",     --"e"
                                                   x"6d",     --"m"
                                                   x"70",     --"p"
                                                   x"3d",     --"="
                                                   x"11",     --"First X in XX.X0
                                                   x"11",     --"Second X in XX.X0
                                                   x"2e",     --"."
                                                   x"11",     --"Third X in XX.X0
                                                   x"35",     --"5"
                                                   x"20",     --" "
                                                   x"46");    --"F"

    constant CLKS_PER_BIT : integer := 10416;    -- 100 MHz / 9600 baud
    constant WAIT_CYCLES  : integer := 20000000; -- 0.2s pause between LCD updates
    signal baud_cnt       : integer range 0 to CLKS_PER_BIT - 1 := 0;
    signal bit_idx        : integer range 0 to 9 := 0;
    signal char_idx       : integer range 0 to 16 := 0;
    signal tx_frame       : std_logic_vector(9 downto 0) := (others => '1');
    signal wait_cnt       : integer range 0 to WAIT_CYCLES := 0;
    signal sending        : std_logic := '0';

	begin
    
    reset_pol_swap <= not CPU_RESETN;
    
	SDA_ALT_IN <= 'Z';
	SCL_ALT_IN <= 'Z';
	

	    
	-- We want to drive the outputs to the TWI interface like we have pull up resistors attached.
	-- So when controller indicates we're high Z, attach the signal to a weak high signal instead.
	PULLUP_SDA: PULLUP PORT MAP ( O=>AD2_SCL );
	PULLUP_SCL: PULLUP PORT MAP ( O=>AD2_SDA );


    PMod_Inst : process(LED)
        variable float_shell : integer;
        variable tenths, ones, onesN: std_logic_vector(7 downto 0);

    begin
        float_shell := ((to_integer(unsigned(LED)) * 10) + 64) / 128;
        
        tenths := std_logic_vector(to_unsigned(((float_shell / 100) mod 10) + 48, 8));
        ones := std_logic_vector(to_unsigned(((float_shell / 10) mod 10) + 48, 8));
        onesN := std_logic_vector(to_unsigned(((float_shell / 1) mod 10) + 48, 8));
        
        out_string <= (x"1b",     --<ESC>
                       x"5b",     --"["
                       x"30",     --"0"
                       x"6a",     --"j"
                       x"20",     --" "
                       x"54",     --"T"
                       x"65",     --"e"
                       x"6d",     --"m"
                       x"70",     --"p"
                       x"3d",     --"="
                       tenths,     --"First X in XX.X0
                       ones,     --"Second X in XX.X0
                       x"2e",     --"."
                       onesN,     --"Third X in XX.X0
                       x"30",     --"0"
                       x"20",     --" "
                       x"43");    --"C"
    end process;


    ADT_Inst : entity work.ADT_Top_Level(Behavioral)
            generic map (
                divisor => 25000000           --Divisor to reach 2 Hz signal
            )
            
            port map (
                clk      => SYS_CLK,
                Reset    => reset_pol_swap,
                Data_Out => LED,                -- Drives LEDs' to keep logic
                SDA      => AD2_SDA,
                SCL      => AD2_SCL
            );

----------------------------------------------------------
--AI UART CODE FOR TESTING
----------------------------------------------------------

    UART_Send : process(SYS_CLK)
        begin
            if rising_edge(SYS_CLK) then
                if reset_pol_swap = '1' then
                    TX       <= '1'; -- UART idle line is high
                    sending  <= '0';
                    baud_cnt <= 0;
                    bit_idx  <= 0;
                    char_idx <= 0;
                    wait_cnt <= 0;
                elsif sending = '0' then
                    TX <= '1';
                    if wait_cnt < WAIT_CYCLES then
                        wait_cnt <= wait_cnt + 1;
                    else
                        wait_cnt <= 0;
                        char_idx <= 0;
                        bit_idx  <= 0;
                        tx_frame <= '1' & out_string(0) & '0'; -- Stop bit & 8-bit char & Start bit
                        sending  <= '1';
                    end if;
                else
                    TX <= tx_frame(0);
                    if baud_cnt < CLKS_PER_BIT - 1 then
                        baud_cnt <= baud_cnt + 1;
                    else
                        baud_cnt <= 0;
                        if bit_idx < 9 then
                            bit_idx  <= bit_idx + 1;
                            tx_frame <= '1' & tx_frame(9 downto 1); -- Shift LSB first
                        else
                            bit_idx <= 0;
                            if char_idx < 16 then
                                char_idx <= char_idx + 1;
                                tx_frame <= '1' & out_string(char_idx + 1) & '0';
                            else
                                sending <= '0'; -- Finished all 17 bytes
                            end if;
                        end if;
                    end if;
                end if;
            end if;
        end process;

end Structural;

