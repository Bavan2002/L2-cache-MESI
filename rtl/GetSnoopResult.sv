//==============================================================================
// Module: GetSnoopResult
// Description: Simulates snoop result generation from other processor caches
// Returns coherence protocol responses: HIT, HITM (Hit Modified), or NOHIT
// Author: Sundarbavan
// Date: October 2025
//==============================================================================

package GetSnoopResult; 
  import ParameterDefinitions::*;
  
  // Snoop Result Types
  typedef enum logic [1:0] {
    SNOOP_NOHIT = 2'b00,  // No hit in other caches
    SNOOP_HIT   = 2'b01,  // Hit in other cache (clean)
    SNOOP_HITM  = 2'b10   // Hit in Modified state (dirty data)
  } snoop_result_e;
  
  // Function: get_snoop_result
  // Simulates snoop response based on address LSBs
  // In real hardware, this would come from actual bus snooping
  function automatic snoop_result_e get_snoop_result(
    input logic [ADDRESS_SIZE-1:0] address
  );
    logic [1:0] addr_lsb;
    addr_lsb = address[1:0];
    
    case (addr_lsb)
      2'b00:   return SNOOP_NOHIT;
      2'b01:   return SNOOP_HIT;
      2'b10:   return SNOOP_HITM;
      default: return SNOOP_NOHIT;
    endcase
  endfunction : get_snoop_result
  
endpackage : GetSnoopResult