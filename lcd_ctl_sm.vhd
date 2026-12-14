library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.numeric_std.all;

entity uart_control_sm is
	port(clk                 : in std_logic;
	     temp_sw             : in std_logic;
	     reset               : in std_logic;
	     in_data             : in std_logic_vector(15 downto 0);
	     tx_data             : out std_logic_vector(7 downto 0);
		 buffer_write        : out std_logic;
		 buffer_reset        : out std_logic;
		 buffer_data_present : in std_logic;
		 buffer_half_full    : in std_logic;
		 buffer_full         : in std_logic);
end uart_control_sm;

architecture behavior of uart_control_sm is

  constant NO_CHARACTERS : integer := 17; --Change back to 17 for testing
  --constant NO_WAITS : integer := 10;  -- use for simulation
  constant NO_WAITS : integer := 2000000; -- use for synthesis
  constant BYTE : integer := 8;
  type output_Character_array is array (0 to NO_CHARACTERS-1) of std_logic_vector(Byte-1 downto 0);
  signal out_string : output_character_array := (x"1b",     --<ESC>
                                                   x"5b",     --"["
                                                   x"30",     --"0"
                                                   x"6a",     --"j"
                                                   x"20",     --" "
                                                   x"54",     --"T"
                                                   x"65",     --"e"
                                                   x"6d",     --"m"
                                                   x"70",     --"p"
                                                   x"3d",     --"="
                                                   x"00",     --"First X in XX.X0
                                                   x"00",     --"Second X in XX.X0
                                                   x"2e",     --"."
                                                   x"00",     --"Third X in XX.X0
                                                   x"30",     --"0"
                                                   x"20",     --" "
                                                   x"43");    --"C"

  type state_type is (START, WRITE, DONE, WRITE_WAIT);
  signal present_state, next_state : state_type;
  subtype count_type is integer range 0 to NO_WAITS;
  signal present_count, next_count : count_type;

	begin
    
    Digits : process(in_data, temp_sw)
        variable int_shell : integer;
        variable tenths, ones, onesN: std_logic_vector(7 downto 0);
    begin
        if (temp_sw = '0') then
            int_shell := to_integer(unsigned(in_data)) * 10 / 128;
                
            tenths := std_logic_vector(to_unsigned(((int_shell / 100) mod 10) + 48, 8));
            ones := std_logic_vector(to_unsigned(((int_shell / 10) mod 10) + 48, 8));
            onesN := std_logic_vector(to_unsigned(((int_shell / 1) mod 10) + 48, 8));
            
            out_string(10) <= tenths;
            out_string(11) <= ones;
            out_string(13) <= onesN;
            out_string(16) <= x"43";
        else 
            int_shell := to_integer(unsigned(in_data));
            int_shell := int_shell * 10 / 128;
            int_shell := (int_shell * 9 ) / 5 + 320; --320 because we scaled it so that we could grab the digits from an integer
            
            tenths := std_logic_vector(to_unsigned(((int_shell / 100) mod 10) + 48, 8));
            ones := std_logic_vector(to_unsigned(((int_shell / 10) mod 10) + 48, 8));
            onesN := std_logic_vector(to_unsigned(((int_shell / 1) mod 10) + 48, 8));
            
            
            out_string(10) <= tenths;
            out_string(11) <= ones;
            out_string(13) <= onesN;
            out_string(16) <= x"46";
        end if;
    end process Digits;
    
    clocked : process(clk,reset)
     begin
       if(reset='1') then 
         present_state <= START;
         present_count <= 0;
      elsif(rising_edge(clk)) then
        present_state <= next_state;
        present_count <= next_count;
      end if;  
    end process clocked;

    nextstate : process(present_state, present_count, buffer_full)
     begin
       case present_state is
         when START =>
           if(buffer_full = '0') then
             next_state <= WRITE;
             next_count <= present_count;
           else
             next_state <= START;
             next_count <= present_count;
           end if;
         when WRITE =>
           next_state <= DONE;
           next_count <= present_count;
         when DONE =>
           if(present_count < NO_CHARACTERS-1) then
             next_state <= START;
             next_count <= present_count + 1;
           else
             next_state <= WRITE_WAIT;
             next_count <= 0;
           end if;
         when WRITE_WAIT =>
           if(present_count < NO_WAITS) then
             next_state <= WRITE_WAIT;
             next_count <= present_count + 1;
          else
             next_state <= START;
             next_count <= 0;
          end if;
       end case;
    end process nextstate;
   
    output : process(present_state)
     begin
       case present_state is
         when START =>
           tx_data <= out_string(present_count);
           buffer_write <= '0';
           buffer_reset <= '0'; 
         when WRITE =>
           tx_data <= out_string(present_count);
           buffer_write <= '1';
           buffer_reset <= '0'; 
         when DONE =>
           tx_data <= out_string(present_count);
           buffer_write <= '0';
           buffer_reset <= '0'; 
         when WRITE_WAIT =>
           tx_data <= out_string(0);
           buffer_write <= '0';
           buffer_reset <= '0';
       end case;
    end process output;


end behavior;