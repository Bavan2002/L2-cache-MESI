//==============================================================================
// Module: PLRU_Update
// Description: Updates Pseudo-LRU state after cache access
// Marks accessed way as most recently used by updating tree path
// Author: Sundarbavan
// Date: October 2025
//==============================================================================

package PLRU_Update;
  import ParameterDefinitions::*;
  
  // Function: plru_update_state
  // Updates PLRU tree when a specific way is accessed
  // Sets all bits along path to make this way the MRU
  function automatic logic [PLRU_SIZE-1:0] plru_update_state(
    input logic [PLRU_SIZE-1:0] current_plru,
    input logic [WAY_SIZE-1:0]  accessed_way
  );
    logic [PLRU_SIZE-1:0] updated_plru;
    logic [PLRU_SIZE-1:0] mask;
    logic [PLRU_SIZE-1:0] value;
    
    // Generate mask and value based on accessed way
    // Each way has a specific pattern to update its path in the tree
    case (accessed_way)
      3'd0: begin  // Way 0: Set bits to point away from way 0
        mask  = 7'b0001011;  // Preserve other bits
        value = 7'b0000000;  // Clear bits 0, 1, 3
      end
      3'd1: begin  // Way 1
        mask  = 7'b0001011;
        value = 7'b0001000;  // Set bit 3
      end
      3'd2: begin  // Way 2
        mask  = 7'b0010011;
        value = 7'b0000010;  // Set bit 1
      end
      3'd3: begin  // Way 3
        mask  = 7'b0010011;
        value = 7'b0010010;  // Set bits 1, 4
      end
      3'd4: begin  // Way 4
        mask  = 7'b0100101;
        value = 7'b0000001;  // Set bit 0
      end
      3'd5: begin  // Way 5
        mask  = 7'b0100101;
        value = 7'b0100001;  // Set bits 0, 5
      end
      3'd6: begin  // Way 6
        mask  = 7'b1000101;
        value = 7'b0000101;  // Set bits 0, 2
      end
      3'd7: begin  // Way 7
        mask  = 7'b1000101;
        value = 7'b1000101;  // Set bits 0, 2, 6
      end
      default: begin
        mask  = 7'b1111111;
        value = 7'b0000000;
      end
    endcase
    
    // Apply update: preserve masked bits, set new values
    updated_plru = (current_plru & ~mask) | value;
    
    return updated_plru;
  endfunction : plru_update_state
  
endpackage : PLRU_Update