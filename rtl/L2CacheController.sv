//==============================================================================
// Module: L2CacheController
// Description: Last-Level (L2) Cache Controller with MESI Coherence Protocol
// Features:
//   - 8-way set associative, 32K sets, 64-byte lines (16MB total)
//   - MESI coherence protocol
//   - Pseudo-LRU replacement policy
//   - Comprehensive performance monitoring
// Author: Sundarbavan
// Date: October 2025
//==============================================================================

import ParameterDefinitions::*;
import CacheStructure::*;
import PLRU_Update::*;
import PLRU_Get::*;
import GetSnoopResult::*;
import PutSnoopResult::*;
import BusOperation::*;
import MessageToCache::*;

module L2CacheController (
  // Clock and Reset
  input  logic                      clk,
  input  logic                      rst_n,          // Active-low reset
  
  // Address and Command Interface
  input  logic [ADDRESS_SIZE-1:0]   addr_in,
  input  logic [FUNCTION_SIZE-1:0]  operation,
  
  // Processor Request Signals
  input  logic                      proc_read,      // Processor read request
  input  logic                      proc_write,     // Processor write request
  
  // Bus Snoop Signals (from other caches)
  input  logic                      bus_read_snoop,
  input  logic                      bus_readx_snoop,
  input  logic                      bus_upgr_snoop,
  input  snoop_result_e             snoop_in,
  
  // Bus Request Outputs (to system bus)
  output logic                      bus_read_req,
  output logic                      bus_readx_req,
  output logic                      bus_upgr_req,
  output logic                      flush_req,
  output snoop_result_e             snoop_out,
  
  // Performance Counters
  output logic [COUNTER_SIZE-1:0]   stat_reads,
  output logic [COUNTER_SIZE-1:0]   stat_writes,
  output logic [COUNTER_SIZE-1:0]   stat_hits,
  output logic [COUNTER_SIZE-1:0]   stat_misses,
  
  // Control Signals
  output logic                      operation_complete
);

  //============================================================================
  // Internal Signals and Storage
  //============================================================================
  
  // Cache Memory
  cache_memory_t cache_memory;
  
  // Address Decomposition
  logic [TAG_SIZE-1:0]        tag_field;
  logic [INDEX_SIZE-1:0]      index_field;
  logic [BYTE_SELECT_SIZE-1:0] byte_offset;
  
  // MESI State Machine
  mesi_state_e current_state;
  mesi_state_e next_state;
  
  // PLRU Management
  logic [PLRU_SIZE-1:0]  plru_current;
  logic [PLRU_SIZE-1:0]  plru_next;
  logic [WAY_SIZE-1:0]   victim_way;
  logic [WAY_SIZE-1:0]   matched_way;
  logic [WAY_SIZE-1:0]   active_way;
  
  // Cache Hit/Miss Detection
  logic cache_hit;
  logic tag_match;
  logic [ASSOCIATIVITY-1:0] way_match_vector;
  logic [3:0] valid_way_count;
  
  // Debug Mode
  string debug_mode;
  
  //============================================================================
  // Address Field Extraction
  //============================================================================
  
  assign {tag_field, index_field, byte_offset} = addr_in;
  
  //============================================================================
  // Cache Initialization Function
  //============================================================================
  
  function automatic void initialize_cache();
    for (int set_idx = 0; set_idx < LLC_SETS_COUNT; set_idx++) begin
      cache_memory[set_idx].plru_bits = '0;
      for (int way_idx = 0; way_idx < ASSOCIATIVITY; way_idx++) begin
        cache_memory[set_idx].lines[way_idx].mesi_state = MESI_INVALID;
        cache_memory[set_idx].lines[way_idx].tag = '0;
      end
    end
  endfunction : initialize_cache
  
  //============================================================================
  // Cache Contents Display Function
  //============================================================================
  
  function automatic void display_cache_contents();
    $display("================================================================================");
    $display("L2 Cache Contents - Valid Lines Only");
    $display("================================================================================");
    $display("Set    | Way | Tag        | MESI State");
    $display("-------|-----|------------|------------");
    
    for (int set_idx = 0; set_idx < LLC_SETS_COUNT; set_idx++) begin
      for (int way_idx = 0; way_idx < ASSOCIATIVITY; way_idx++) begin
        if (cache_memory[set_idx].lines[way_idx].mesi_state != MESI_INVALID) begin
          $display("%6d | %3d | 0x%08h | %s", 
                   set_idx, way_idx,
                   cache_memory[set_idx].lines[way_idx].tag,
                   cache_memory[set_idx].lines[way_idx].mesi_state.name());
        end
      end
    end
    $display("================================================================================");
  endfunction : display_cache_contents
  
  //============================================================================
  // Tag Matching and Hit Detection Logic
  //============================================================================
  
  always_comb begin
    way_match_vector = '0;
    tag_match = 1'b0;
    matched_way = '0;
    valid_way_count = '0;
    
    // Check all ways in the indexed set for tag match
    for (int way = 0; way < ASSOCIATIVITY; way++) begin
      if (cache_memory[index_field].lines[way].tag == tag_field &&
          cache_memory[index_field].lines[way].mesi_state != MESI_INVALID) begin
        way_match_vector[way] = 1'b1;
        tag_match = 1'b1;
        matched_way = way[WAY_SIZE-1:0];
      end
      
      // Count valid ways
      if (cache_memory[index_field].lines[way].mesi_state != MESI_INVALID) begin
        valid_way_count = valid_way_count + 1;
      end
    end
    
    cache_hit = tag_match;
  end
  
  //============================================================================
  // Victim Selection and PLRU Logic
  //============================================================================
  
  always_comb begin
    plru_current = cache_memory[index_field].plru_bits;
    
    if (cache_hit) begin
      // Hit: update PLRU for the matched way
      active_way = matched_way;
      plru_next = plru_update_state(plru_current, active_way);
      victim_way = '0;  // Don't care on hit
    end else begin
      // Miss: get victim way from PLRU
      victim_way = plru_get_victim_way(plru_current);
      active_way = victim_way;
      plru_next = plru_update_state(plru_current, active_way);
    end
  end
  
  //============================================================================
  // MESI Next State Logic
  //============================================================================
  
  always_comb begin
    // Default values
    next_state = current_state;
    bus_read_req = 1'b0;
    bus_readx_req = 1'b0;
    bus_upgr_req = 1'b0;
    flush_req = 1'b0;
    snoop_out = SNOOP_NOHIT;
    
    case (current_state)
      //----------------------------------------------------------------------
      // MODIFIED State
      //----------------------------------------------------------------------
      MESI_MODIFIED: begin
        if (proc_read || proc_write) begin
          // Read/Write hit in Modified - stay Modified
          next_state = MESI_MODIFIED;
        end else if (bus_read_snoop) begin
          // Another cache reading - transition to Shared, flush data
          next_state = MESI_SHARED;
          flush_req = 1'b1;
          snoop_out = SNOOP_HITM;
        end else if (bus_readx_snoop) begin
          // Another cache wants exclusive - invalidate, flush data
          next_state = MESI_INVALID;
          flush_req = 1'b1;
          snoop_out = SNOOP_HITM;
        end else begin
          next_state = MESI_MODIFIED;
        end
      end
      
      //----------------------------------------------------------------------
      // EXCLUSIVE State
      //----------------------------------------------------------------------
      MESI_EXCLUSIVE: begin
        if (proc_read) begin
          // Read hit in Exclusive - stay Exclusive
          next_state = MESI_EXCLUSIVE;
        end else if (proc_write) begin
          // Write hit in Exclusive - transition to Modified (silent upgrade)
          next_state = MESI_MODIFIED;
        end else if (bus_read_snoop) begin
          // Another cache reading - transition to Shared
          next_state = MESI_SHARED;
          snoop_out = SNOOP_HIT;
        end else if (bus_readx_snoop) begin
          // Another cache wants exclusive - invalidate
          next_state = MESI_INVALID;
          snoop_out = SNOOP_NOHIT;
        end else begin
          next_state = MESI_EXCLUSIVE;
        end
      end
      
      //----------------------------------------------------------------------
      // SHARED State
      //----------------------------------------------------------------------
      MESI_SHARED: begin
        if (proc_read) begin
          // Read hit in Shared - stay Shared
          next_state = MESI_SHARED;
        end else if (proc_write) begin
          // Write hit in Shared - upgrade to Modified
          next_state = MESI_MODIFIED;
          bus_upgr_req = 1'b1;  // Invalidate other copies
        end else if (bus_read_snoop) begin
          // Another cache reading - stay Shared
          next_state = MESI_SHARED;
          snoop_out = SNOOP_HIT;
        end else if (bus_readx_snoop || bus_upgr_snoop) begin
          // Another cache wants exclusive - invalidate
          next_state = MESI_INVALID;
          snoop_out = SNOOP_NOHIT;
        end else begin
          next_state = MESI_SHARED;
        end
      end
      
      //----------------------------------------------------------------------
      // INVALID State
      //----------------------------------------------------------------------
      MESI_INVALID: begin
        if (proc_read) begin
          // Read miss - fetch line
          bus_read_req = 1'b1;
          if (snoop_in == SNOOP_HIT || snoop_in == SNOOP_HITM) begin
            next_state = MESI_SHARED;  // Other caches have copy
          end else begin
            next_state = MESI_EXCLUSIVE;  // Exclusive ownership
          end
        end else if (proc_write) begin
          // Write miss - fetch with exclusive ownership
          bus_readx_req = 1'b1;
          next_state = MESI_MODIFIED;
        end else begin
          // Snoop on invalid line - stay invalid
          next_state = MESI_INVALID;
          snoop_out = SNOOP_NOHIT;
        end
      end
      
      default: begin
        next_state = MESI_INVALID;
      end
    endcase
  end
  
  //============================================================================
  // Sequential Logic: State Update and Cache Storage
  //============================================================================
  
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      initialize_cache();
    end else begin
      // Update MESI state
      cache_memory[index_field].lines[active_way].mesi_state <= next_state;
      
      // Update tag on miss
      if (!cache_hit) begin
        cache_memory[index_field].lines[active_way].tag <= tag_field;
      end
      
      // Update PLRU state
      cache_memory[index_field].plru_bits <= plru_next;
    end
  end
  
  //============================================================================
  // Bus Operation and L1 Communication
  //============================================================================
  
  always_comb begin
    // Get debug mode from plusargs
    if (!$value$plusargs("MODE=%s", debug_mode)) begin
      debug_mode = "SILENT";
    end
    
    // Generate bus operations based on requests
    if (bus_read_req) begin
      void'(execute_bus_operation(BUS_READ, addr_in, debug_mode));
      send_message_to_l1(MSG_SEND_LINE, addr_in, debug_mode);
    end else if (bus_readx_req) begin
      void'(execute_bus_operation(BUS_RWIM, addr_in, debug_mode));
      send_message_to_l1(MSG_SEND_LINE, addr_in, debug_mode);
    end else if (bus_upgr_req) begin
      void'(execute_bus_operation(BUS_INVALIDATE, addr_in, debug_mode));
      send_message_to_l1(MSG_GET_LINE, addr_in, debug_mode);
    end else if (flush_req) begin
      void'(execute_bus_operation(BUS_WRITE, addr_in, debug_mode));
      if (bus_read_snoop) begin
        send_message_to_l1(MSG_GET_LINE, addr_in, debug_mode);
      end
      if (bus_readx_snoop) begin
        send_message_to_l1(MSG_GET_LINE, addr_in, debug_mode);
        send_message_to_l1(MSG_INVALIDATE_LINE, addr_in, debug_mode);
      end
    end
    
    // Handle snoop-triggered messages
    if (bus_upgr_snoop && current_state == MESI_SHARED) begin
      send_message_to_l1(MSG_GET_LINE, addr_in, debug_mode);
      send_message_to_l1(MSG_INVALIDATE_LINE, addr_in, debug_mode);
    end
    
    if (bus_read_snoop && (current_state == MESI_EXCLUSIVE || current_state == MESI_SHARED)) begin
      send_message_to_l1(MSG_GET_LINE, addr_in, debug_mode);
    end
    
    // Report snoop results
    if (bus_read_snoop) begin
      report_snoop_result(addr_in, snoop_out, debug_mode);
    end
    
    // Handle evictions
    if (!cache_hit && valid_way_count == ASSOCIATIVITY) begin
      logic [ADDRESS_SIZE-1:0] evict_addr;
      evict_addr = {cache_memory[index_field].lines[victim_way].tag, 
                    index_field, byte_offset};
      send_message_to_l1(MSG_EVICT_LINE, evict_addr, debug_mode);
    end
  end
  
  //============================================================================
  // Performance Counter Logic
  //============================================================================
  
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      stat_reads <= '0;
      stat_writes <= '0;
      stat_hits <= '0;
      stat_misses <= '0;
      operation_complete <= 1'b0;
    end else begin
      operation_complete <= 1'b1;  // Default to complete
      
      case (operation)
        OP_READ_L1_DATA, OP_READ_L1_INST: begin
          stat_reads <= stat_reads + 1;
          if (cache_hit) begin
            stat_hits <= stat_hits + 1;
          end else begin
            stat_misses <= stat_misses + 1;
            if (debug_mode == "DEBUG") begin
              $display("[DEBUG] Read Miss - Set: %0d, Tag: 0x%0h, Victim Way: %0d",
                       index_field, tag_field, victim_way);
            end
          end
        end
        
        OP_WRITE_L1_DATA: begin
          stat_writes <= stat_writes + 1;
          if (cache_hit) begin
            stat_hits <= stat_hits + 1;
          end else begin
            stat_misses <= stat_misses + 1;
            if (debug_mode == "DEBUG") begin
              $display("[DEBUG] Write Miss - Set: %0d, Tag: 0x%0h, Victim Way: %0d",
                       index_field, tag_field, victim_way);
            end
          end
        end
        
        OP_CLEAR_CACHE: begin
          initialize_cache();
          stat_reads <= '0;
          stat_writes <= '0;
          stat_hits <= '0;
          stat_misses <= '0;
        end
        
        OP_PRINT_CACHE: begin
          display_cache_contents();
        end
        
        default: begin
          // Snoop operations don't update counters
        end
      endcase
    end
  end
  
  //============================================================================
  // Current State Tracking
  //============================================================================
  
  always_comb begin
    current_state = cache_memory[index_field].lines[active_way].mesi_state;
  end
  
endmodule : L2CacheController
