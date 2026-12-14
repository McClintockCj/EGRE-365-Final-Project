library IEEE;
use ieee.std_logic_1164.all;

Entity ADC_TB is

End entity;

architecture test of ADC_TB is
--Signals needed for ADC Top_Level
signal CPU_RESETN_sig : STD_LOGIC := '1';
signal SW_sig         : STD_LOGIC := '0'; --Switch from board to change from F to C
signal CLK            : STD_LOGIC := '0';
signal AD2_SCL_SIG    : STD_LOGIC := '0';
signal AD2_SDA_Sig    : STD_LOGIC := '0';
signal LED_sig        : STD_LOGIC_VECTOR(15 downto 0);
signal SCL_ALT_IN_sig : STD_LOGIC;
signal SDA_ALT_IN_sig : STD_LOGIC;
signal TX_Port_sig    : STD_Logic;
signal RX_Port_sig    : STD_LOGIC := '1';

--TWI Testbench Procedure
-- This procedure waits for N number of falling edges on the specified
	-- clock signal
	
	procedure waitclocks(signal clock : std_logic;
                       N : INTEGER) is
		begin
			for i in 1 to N loop
				wait until clock'event and clock='0';	-- wait on falling edge
			end loop;
	end waitclocks;
begin

--Instance ADC
ADC : entity work.ADC_toplevel(structural) 
    Port map(CPU_RESETN => CPU_RESETN_Sig,
           SW => SW_Sig,
           SYS_CLK => CLK,
           AD2_SCL => AD2_SCL_Sig,
           AD2_SDA => AD2_SDA_Sig,
           LED => LED_Sig,
           SCL_ALT_IN => SCL_ALT_IN_Sig,
           SDA_ALT_IN => SDA_ALT_IN_Sig,
           TX_Port => TX_Port_Sig,
           RX_Port => RX_Port_Sig);

--Create process to generate CLK signal
Clock_Generate : process(CLK) is
begin  
    CLK <= NOT CLK after 5ns;
end process;

--Generate switch signal to swap to fahrenheit
SW_Sig <= '1' after 700 us;

--Copied SCL Bus info from given TWI IP Core TB
fsm_stim : process
	   begin
	   waitclocks(CLK, 10);
	   CPU_RESETN_Sig <= '0';
	   waitclocks(CLK, 2);
	   CPU_RESETN_Sig <= '1';
	   
	   wait;
    end process fsm_stim;
	
	slave_stimulus : process
      begin
		AD2_SDA_Sig <= 'H';						-- not driven
		AD2_SCL_SIG <= 'H';						-- not driven

										-- address write
		waitclocks(AD2_SCL_SIG, 9);			-- wait for transmission time
		AD2_SDA_Sig <= '0';
		waitclocks(AD2_SCL_SIG, 1);			-- wait for ack time
		AD2_SDA_Sig <= 'H';

-------------------------------------------------------------------------------------------------------------------------------
------------------------------------- FIRST 2 BYTES - 0x0C80 ------------------------------------------------------------------

        AD2_SDA_Sig <= '0';                    -- MSB (upper byte)
        waitclocks(AD2_SCL_SIG, 1);    
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';                    -- LSB
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';                    -- Release bus

        
        waitclocks(AD2_SCL_SIG, 1);            
        AD2_SDA_Sig <= 'H';                    -- MSB (lower byte)
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';                    -- LSB (lower byte)
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        
        --Wait for the starting edge before starting next read
        wait until falling_edge(AD2_SDA_Sig) and (AD2_SCL_SIG = '1' or AD2_SCL_SIG = 'H');
        waitclocks(AD2_SCL_SIG, 9);
-------------------------------------------------------------------------------------------------------------------------------
-------------------------------------SECOND 2 BYTES - 0x0BE6 ------------------------------------------------------------------
       
        waitclocks(AD2_SCL_SIG, 10);            -- wait for transmission time
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);            -- wait for ack time
        AD2_SDA_Sig <= 'H';
                                       
        AD2_SDA_Sig <= '0';                    -- MSB (upper byte)
        waitclocks(AD2_SCL_SIG, 1);    
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';                    -- LSB
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';                    -- Release bus

  
        waitclocks(AD2_SCL_SIG, 1);            
        AD2_SDA_Sig <= 'H';                    -- MSB (lower byte)
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';                    -- LSB (lower byte)
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        
        --Wait for the starting edge before starting next read
        wait until falling_edge(AD2_SDA_Sig) and (AD2_SCL_SIG = '1' or AD2_SCL_SIG = 'H');
        waitclocks(AD2_SCL_SIG, 9);
        -------------------------------------------------------------------------------------------------------------------------------
        -------------------------------------THIRD 2 BYTES - 0x0E00 -------------------------------------------------------------------
               
        waitclocks(AD2_SCL_SIG, 10);            -- wait for transmission time
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);            -- wait for ack time
        AD2_SDA_Sig <= 'H';
                                        
        AD2_SDA_Sig <= '0';                    -- MSB (upper byte)
        waitclocks(AD2_SCL_SIG, 1);    
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';                    -- LSB
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';                    -- Release bus
        
                
        waitclocks(AD2_SCL_SIG, 1);            
        AD2_SDA_Sig <= '0';                    -- MSB (lower byte)
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= '0';                    -- LSB (lower byte)
        waitclocks(AD2_SCL_SIG, 1);
        AD2_SDA_Sig <= 'H';

        wait; -- stop the process to avoid an infinite loop

	end process slave_stimulus;

end architecture;