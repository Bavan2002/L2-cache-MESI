//==============================================================================
// Module: BusOperation
// Description: Simulates system bus operations and snoop result capture
// Supports READ, WRITE, INVALIDATE, and RWIM (Read With Intent to Modify)
// Author: Sundarbavan
// Date: October 2025
//==============================================================================

package BusOperation;
  import ParameterDefinitions::*;
  import GetSnoopResult::*;
  
  // Bus Operation Types
  typedef enum logic [2:0] {
    BUS_READ       = 3'd1,  // Read operation on system bus
    BUS_WRITE      = 3'd2,  // Write-back operation
    BUS_INVALIDATE = 3'd3,  // Invalidate in other caches
    BUS_RWIM       = 3'd4   // Read with intent to modify (exclusive read)
  } bus_operation_e;
  
  // Function: execute_bus_operation
  // Simulates a bus transaction and captures snoop responses
  function automatic snoop_result_e execute_bus_operation(
    input bus_operation_e          operation,
    input logic [ADDRESS_SIZE-1:0] address,
    input string                   debug_mode
  );
    snoop_result_e result;
    
    // Simulate snoop result from other caches
    result = get_snoop_result(address);
    
    // Display bus operation if in debug/normal mode
    if (debug_mode == "NORMAL" || debug_mode == "DEBUG") begin
      $display("[BUS_OP] Operation: %s | Address: 0x%0h | Snoop: %s", 
               operation.name(), address, result.name());
    end
    
    return result;
  endfunction : execute_bus_operation
  
endpackage : BusOperation
