//==============================================================================
// Module: MessageToCache
// Description: L2-to-L1 cache communication interface
// Manages messages for line transfers, invalidations, and evictions
// Author: Sundarbavan
// Date: October 2025
//==============================================================================

package MessageToCache;
  import ParameterDefinitions::*;
  
  // L2-to-L1 Message Types
  typedef enum logic [2:0] {
    MSG_GET_LINE        = 3'd1,  // Request line from L1 (for writeback)
    MSG_SEND_LINE       = 3'd2,  // Send line to L1 (cache fill)
    MSG_INVALIDATE_LINE = 3'd3,  // Invalidate line in L1
    MSG_EVICT_LINE      = 3'd4   // Evict line from L2 (notify L1)
  } l2_to_l1_msg_e;
  
  // Function: send_message_to_l1
  // Sends a message to the L1 cache
  function automatic void send_message_to_l1(
    input l2_to_l1_msg_e           message_type,
    input logic [ADDRESS_SIZE-1:0] address,
    input string                   debug_mode
  );
    if (debug_mode == "NORMAL" || debug_mode == "DEBUG") begin
      $display("[L2->L1] Message: %s | Address: 0x%0h", 
               message_type.name(), address);
    end
  endfunction : send_message_to_l1
  
endpackage : MessageToCache
