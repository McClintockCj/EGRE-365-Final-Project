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
    --LCD signals
    signal sclk : std_logic;
    signal uart_tx_data_in      : std_logic_vector(7 downto 0);
    signal write_to_uart_tx     : std_logic;
    signal uart_tx_data_present : std_logic;
    signal uart_tx_half_full    : std_logic;
    signal uart_tx_full         : std_logic;
    signal uart_tx_reset        : std_logic;
    signal Temp_Data : std_logic_vector(15 downto 0);
    signal TX : std_logic;
    --
    -- Signals used to define baud rate
    --
    signal baud_count   : integer range 0 to 100 := 0; 
    signal en_16_x_baud : std_logic := '0';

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


    --Instantiate LCD controller------------------------------------------------------------------
    
    CLK_DIV : ENTITY work.clock_divider(behavior)
	             Generic MAP(Divisor => 10)
                 PORT MAP(clk => SYS_CLK, sclk => SCLK);
                 
    uart_ctl_sm : entity work.uart_control_sm(behavior)
	  port map(clk => SCLK,
	           reset => reset_pol_swap,
			   tx_data => uart_tx_data_in,
			   in_data => Temp_Data,
			   buffer_write => write_to_uart_tx,
			   buffer_reset => uart_tx_reset,
			   buffer_data_present => uart_tx_data_present,
			   buffer_half_full => uart_tx_half_full,
			   buffer_full => uart_tx_full);
			   
    -----------------------------------------------------------------------------------------
    -- RS232 (UART) baud rate 
    -----------------------------------------------------------------------------------------
    --
    -- To set serial communication baud rate to 9600 with a 10MHz clock, count must be 64
    -- see Baud rate calculator 

    baud_rate: process(SCLK)
      begin
      if rising_edge(SCLK) then
        if baud_count = 64 then                    -- counts 65 states including zero - 10 MHz clock
          baud_count <= 0;
          en_16_x_baud <= '1';                     -- single cycle enable pulse
         else
          baud_count <= baud_count + 1;
          en_16_x_baud <= '0';
        end if;
      end if;
    end process baud_rate;
    
    LED <= Temp_Data;
    
    uart_tx_comp : entity work.uart_tx6(low_level_definition)
      port map (data_in => uart_tx_data_in,
                en_16_x_baud => en_16_x_baud,
                serial_out => TX,
                buffer_write => write_to_uart_tx,
                buffer_data_present => uart_tx_data_present,
                buffer_half_full => uart_tx_half_full,
                buffer_full => uart_tx_full,
                buffer_reset => uart_tx_reset,              
                clk => SCLK);
    
    ---------------------------------------------------------------------------------------------

    ADT_Inst : entity work.ADT_Top_Level(Behavioral)
            generic map (
                divisor => 25000000           --Divisor to reach 2 Hz signal
            )
            
            port map (
                clk      => SYS_CLK,
                Reset    => reset_pol_swap,
                Data_Out => Temp_Data,                -- Drives LEDs' to keep logic
                SDA      => AD2_SDA,
                SCL      => AD2_SCL
            );

end Structural;

