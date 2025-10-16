//==============================================================================
// Module: CacheStructure
// Description: Structural definitions for L2 cache memory hierarchy
// Implements MESI coherence protocol with PLRU replacement
// Author: Sundarbavan
// Date: October 2025
//==============================================================================

package CacheStructure;
  import ParameterDefinitions::*;
  
  // MESI Coherence Protocol States
  typedef enum logic [1:0] {
    MESI_INVALID   = 2'b00,  // Line is invalid (not present or invalidated)
    MESI_SHARED    = 2'b01,  // Line is clean, may exist in other caches
    MESI_MODIFIED  = 2'b10,  // Line is dirty, exclusive ownership
    MESI_EXCLUSIVE = 2'b11   // Line is clean, exclusive ownership
  } mesi_state_e;
  
  // Cache Line Structure
  typedef struct packed {
    mesi_state_e         mesi_state;     // Coherence state
    logic [TAG_SIZE-1:0] tag;            // Address tag field
  } cache_line_s;
  
  // Cache Set Structure (8-way set associative)
  typedef struct packed {
    logic [PLRU_SIZE-1:0]             plru_bits;  // Pseudo-LRU replacement bits
    cache_line_s [ASSOCIATIVITY-1:0]  lines;      // Array of cache lines in set
  } cache_set_s;
  
  // Complete Cache Structure
  typedef cache_set_s [LLC_SETS_COUNT-1:0] cache_memory_t;
  
endpackage : CacheStructure