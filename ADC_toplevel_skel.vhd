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

Library UNISIM;
use UNISIM.vcomponents.all;

entity ADC_toplevel is
    Port ( CPU_RESETN : in	  STD_LOGIC;
           SYS_CLK    : in	  STD_LOGIC;
           AD2_SCL    : inout STD_LOGIC;
           AD2_SDA    : inout STD_LOGIC;
           LED        : out	  STD_LOGIC_VECTOR(15 downto 0);
           SCL_ALT_IN : inout STD_LOGIC;
           SDA_ALT_IN : inout STD_LOGIC);
end ADC_toplevel;

architecture Structural of ADC_toplevel is

  
	begin

	SDA_ALT_IN <= 'Z';
	SCL_ALT_IN <= 'Z';
	    
	-- We want to drive the outputs to the TWI interface like we have pull up resistors attached.
	-- So when controller indicates we're high Z, attach the signal to a weak high signal instead.
	PULLUP_SDA: PULLUP PORT MAP ( O=>AD2_SCL );
	PULLUP_SCL: PULLUP PORT MAP ( O=>AD2_SDA );

------------------------------------------------------------------------
-- Implementation - structural components go here
------------------------------------------------------------------------


end Structural;

