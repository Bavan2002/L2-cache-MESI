//==============================================================================
// Module: PutSnoopResult
// Description: Reports snoop results to the system bus
// Used for cache coherence protocol communication
// Author: Sundarbavan
// Date: October 2025
//==============================================================================

package PutSnoopResult;
  import ParameterDefinitions::*;
  import GetSnoopResult::*;
  
  // Function: report_snoop_result
  // Outputs the snoop result to system bus/display
  function automatic void report_snoop_result(
    input logic [ADDRESS_SIZE-1:0] address,
    input snoop_result_e           snoop_result,
    input string                   debug_mode
  );
    if (debug_mode == "NORMAL" || debug_mode == "DEBUG") begin
      $display("[SNOOP] Address: 0x%0h | Result: %s", 
               address, snoop_result.name());
    end
  endfunction : report_snoop_result
  
endpackage : PutSnoopResult
