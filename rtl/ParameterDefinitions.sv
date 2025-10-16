//==============================================================================
// Module: ParameterDefinitions
// Description: System-wide configuration parameters for L2 cache controller
// Author: Sundarbavan
// Date: October 2025
//==============================================================================

package ParameterDefinitions;
  
  // Cache Architecture Parameters
  parameter int LLC_LINE_SIZE    = 64;           // Cache line size in bytes
  parameter int ASSOCIATIVITY    = 8;            // Number of ways per set
  parameter int LLC_SETS_COUNT   = 2**15;        // Total number of cache sets (32K sets)
  parameter int ADDRESS_SIZE     = 32;           // Address bus width in bits
  parameter int LLC_LINES_COUNT  = LLC_SETS_COUNT * ASSOCIATIVITY;
  
  // Derived Address Field Widths
  parameter int BYTE_SELECT_SIZE = $clog2(LLC_LINE_SIZE);     // 6 bits for 64-byte line
  parameter int INDEX_SIZE       = $clog2(LLC_SETS_COUNT);    // 15 bits for 32K sets
  parameter int TAG_SIZE         = ADDRESS_SIZE - (BYTE_SELECT_SIZE + INDEX_SIZE); // 11 bits
  parameter int WAY_SIZE         = $clog2(ASSOCIATIVITY);     // 3 bits for 8-way
  
  // Replacement Policy Parameters
  parameter int PLRU_SIZE        = 7;            // Pseudo-LRU tree bits for 8-way
  
  // Control and Statistics Parameters
  parameter int FUNCTION_SIZE    = 4;            // Operation command width
  parameter int COUNTER_SIZE     = 32;           // Performance counter width (increased for reliability)
  
  // Operation Codes
  typedef enum logic [FUNCTION_SIZE-1:0] {
    OP_READ_L1_DATA    = 4'd0,  // L1 Data Cache Read
    OP_WRITE_L1_DATA   = 4'd1,  // L1 Data Cache Write
    OP_READ_L1_INST    = 4'd2,  // L1 Instruction Cache Read
    OP_SNOOP_INVALIDATE = 4'd3, // Snooped invalidate from bus
    OP_SNOOP_READ      = 4'd4,  // Snooped read from bus
    OP_SNOOP_WRITE     = 4'd5,  // Snooped write from bus  
    OP_SNOOP_RWIM      = 4'd6,  // Snooped read with intent to modify
    OP_RESERVED        = 4'd7,  // Reserved for future use
    OP_CLEAR_CACHE     = 4'd8,  // Reset cache state
    OP_PRINT_CACHE     = 4'd9   // Display cache contents
  } cache_operation_e;
  
endpackage : ParameterDefinitions
