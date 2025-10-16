//==============================================================================
// Module: PLRU_Get
// Description: Pseudo-LRU (PLRU) victim selection for 8-way set associative cache
// Uses a binary tree approach with 7 bits to track LRU information
// Author: Sundarbavan
// Date: October 2025
//==============================================================================

package PLRU_Get;
  import ParameterDefinitions::*;
  
  // Function: plru_get_victim_way
  // Determines which way to evict based on PLRU tree state
  // Tree structure for 8-way:
  //           bit[0]
  //         /        \
  //     bit[1]      bit[2]
  //     /    \      /    \
  //  bit[3] bit[4] bit[5] bit[6]
  //  /  \   /  \   /  \   /  \
  // W0 W1 W2 W3 W4 W5 W6 W7
  
  function automatic logic [WAY_SIZE-1:0] plru_get_victim_way(
    input logic [PLRU_SIZE-1:0] plru_state
  );
    logic [WAY_SIZE-1:0] victim_way;
    
    // Traverse tree based on PLRU bits (0 = go left, 1 = go right)
    if (plru_state[0] == 1'b0) begin
      // Left subtree (ways 4-7)
      if (plru_state[2] == 1'b0) begin
        // Ways 6-7
        victim_way = plru_state[6] ? 3'd6 : 3'd7;
      end else begin
        // Ways 4-5
        victim_way = plru_state[5] ? 3'd4 : 3'd5;
      end
    end else begin
      // Right subtree (ways 0-3)
      if (plru_state[1] == 1'b0) begin
        // Ways 2-3
        victim_way = plru_state[4] ? 3'd2 : 3'd3;
      end else begin
        // Ways 0-1
        victim_way = plru_state[3] ? 3'd0 : 3'd1;
      end
    end
    
    return victim_way;
  endfunction : plru_get_victim_way
  
endpackage : PLRU_Get

