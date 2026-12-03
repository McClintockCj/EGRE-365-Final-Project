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
           SDA_ALT_IN : inout STD_LOGIC);
end ADC_toplevel;

architecture Structural of ADC_toplevel is

    signal reset_pol_swap : std_logic;
    signal decimal_temp : std_logic_vector(15 downto 0);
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
        float_shell := to_integer(unsigned(LED)) * 10 / 128;
        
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
                       x"35",     --"5"
                       x"20",     --" "
                       x"46");    --"F"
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

end Structural;

