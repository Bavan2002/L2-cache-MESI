//==============================================================================
// Testbench: tb_L2CacheController
// Description: Comprehensive testbench for L2 Cache Controller
// Tests MESI protocol, PLRU replacement, and performance monitoring
// Author: Sundarbavan
// Date: October 2025
//==============================================================================

`timescale 1ns/1ps

import ParameterDefinitions::*;
import CacheStructure::*;
import GetSnoopResult::*;

module tb_L2CacheController;

  //============================================================================
  // Clock and Reset
  //============================================================================
  
  logic clk;
  logic rst_n;
  
  //============================================================================
  // DUT Interface Signals
  //============================================================================
  
  logic [ADDRESS_SIZE-1:0]   addr_in;
  logic [FUNCTION_SIZE-1:0]  operation;
  logic                      proc_read;
  logic                      proc_write;
  logic                      bus_read_snoop;
  logic                      bus_readx_snoop;
  logic                      bus_upgr_snoop;
  snoop_result_e             snoop_in;
  logic                      bus_read_req;
  logic                      bus_readx_req;
  logic                      bus_upgr_req;
  logic                      flush_req;
  snoop_result_e             snoop_out;
  logic [COUNTER_SIZE-1:0]   stat_reads;
  logic [COUNTER_SIZE-1:0]   stat_writes;
  logic [COUNTER_SIZE-1:0]   stat_hits;
  logic [COUNTER_SIZE-1:0]   stat_misses;
  logic                      operation_complete;
  
  //============================================================================
  // Test Control Variables
  //============================================================================
  
  int test_count;
  int pass_count;
  int fail_count;
  
  //============================================================================
  // DUT Instantiation
  //============================================================================
  
  L2CacheController dut (
    .clk                (clk),
    .rst_n              (rst_n),
    .addr_in            (addr_in),
    .operation          (operation),
    .proc_read          (proc_read),
    .proc_write         (proc_write),
    .bus_read_snoop     (bus_read_snoop),
    .bus_readx_snoop    (bus_readx_snoop),
    .bus_upgr_snoop     (bus_upgr_snoop),
    .snoop_in           (snoop_in),
    .bus_read_req       (bus_read_req),
    .bus_readx_req      (bus_readx_req),
    .bus_upgr_req       (bus_upgr_req),
    .flush_req          (flush_req),
    .snoop_out          (snoop_out),
    .stat_reads         (stat_reads),
    .stat_writes        (stat_writes),
    .stat_hits          (stat_hits),
    .stat_misses        (stat_misses),
    .operation_complete (operation_complete)
  );
  
  //============================================================================
  // Clock Generation
  //============================================================================
  
  initial begin
    clk = 0;
    forever #5 clk = ~clk;  // 100MHz clock (10ns period)
  end
  
  //============================================================================
  // Utility Tasks
  //============================================================================
  
  // Reset the DUT
  task automatic reset_dut();
    rst_n = 0;
    addr_in = '0;
    operation = OP_CLEAR_CACHE;
    proc_read = 0;
    proc_write = 0;
    bus_read_snoop = 0;
    bus_readx_snoop = 0;
    bus_upgr_snoop = 0;
    snoop_in = SNOOP_NOHIT;
    @(posedge clk);
    @(posedge clk);
    rst_n = 1;
    @(posedge clk);
  endtask
  
  // Wait for operation to complete
  task automatic wait_complete();
    wait(operation_complete);
    @(posedge clk);
  endtask
  
  // Perform a processor read
  task automatic do_proc_read(
    input logic [ADDRESS_SIZE-1:0] address,
    input snoop_result_e           snoop_response = SNOOP_NOHIT
  );
    operation = OP_READ_L1_DATA;
    addr_in = address;
    proc_read = 1;
    proc_write = 0;
    bus_read_snoop = 0;
    bus_readx_snoop = 0;
    bus_upgr_snoop = 0;
    snoop_in = snoop_response;
    @(posedge clk);
    wait_complete();
    proc_read = 0;
  endtask
  
  // Perform a processor write
  task automatic do_proc_write(
    input logic [ADDRESS_SIZE-1:0] address
  );
    operation = OP_WRITE_L1_DATA;
    addr_in = address;
    proc_read = 0;
    proc_write = 1;
    bus_read_snoop = 0;
    bus_readx_snoop = 0;
    bus_upgr_snoop = 0;
    snoop_in = SNOOP_NOHIT;
    @(posedge clk);
    wait_complete();
    proc_write = 0;
  endtask
  
  // Perform a bus snoop read
  task automatic do_bus_read_snoop(
    input logic [ADDRESS_SIZE-1:0] address
  );
    operation = OP_SNOOP_READ;
    addr_in = address;
    proc_read = 0;
    proc_write = 0;
    bus_read_snoop = 1;
    bus_readx_snoop = 0;
    bus_upgr_snoop = 0;
    @(posedge clk);
    wait_complete();
    bus_read_snoop = 0;
  endtask
  
  // Check test result
  task automatic check_test(
    input string test_name,
    input logic  condition
  );
    test_count++;
    if (condition) begin
      $display("[PASS] %s", test_name);
      pass_count++;
    end else begin
      $display("[FAIL] %s", test_name);
      fail_count++;
    end
  endtask
  
  // Display statistics
  task automatic display_stats();
    $display("\n--- Cache Statistics ---");
    $display("Reads:  %0d", stat_reads);
    $display("Writes: %0d", stat_writes);
    $display("Hits:   %0d", stat_hits);
    $display("Misses: %0d", stat_misses);
    if (stat_reads + stat_writes > 0) begin
      real hit_rate = (stat_hits * 100.0) / (stat_reads + stat_writes);
      $display("Hit Rate: %.2f%%", hit_rate);
    end
  endtask
  
  //============================================================================
  // Test Scenarios
  //============================================================================
  
  initial begin
    test_count = 0;
    pass_count = 0;
    fail_count = 0;
    
    $display("================================================================================");
    $display("L2 Cache Controller Testbench");
    $display("================================================================================");
    
    // Initialize
    reset_dut();
    
    //--------------------------------------------------------------------------
    // Test 1: Basic Read Miss -> Exclusive
    //--------------------------------------------------------------------------
    $display("\n--- Test 1: Read Miss to Exclusive State ---");
    do_proc_read(32'h1000_0000, SNOOP_NOHIT);
    check_test("Read miss increments read counter", stat_reads == 1);
    check_test("Read miss increments miss counter", stat_misses == 1);
    check_test("Bus read requested on miss", bus_read_req == 1);
    
    //--------------------------------------------------------------------------
    // Test 2: Read Hit in Exclusive
    //--------------------------------------------------------------------------
    $display("\n--- Test 2: Read Hit in Exclusive State ---");
    logic [COUNTER_SIZE-1:0] prev_hits = stat_hits;
    do_proc_read(32'h1000_0000, SNOOP_NOHIT);
    check_test("Read hit increments hit counter", stat_hits == prev_hits + 1);
    
    //--------------------------------------------------------------------------
    // Test 3: Write Hit in Exclusive -> Modified
    //--------------------------------------------------------------------------
    $display("\n--- Test 3: Write Hit Exclusive -> Modified ---");
    do_proc_write(32'h1000_0000);
    check_test("Write hit increments hit counter", stat_hits == prev_hits + 2);
    check_test("Write increments write counter", stat_writes == 1);
    
    //--------------------------------------------------------------------------
    // Test 4: Write Hit in Modified (stays Modified)
    //--------------------------------------------------------------------------
    $display("\n--- Test 4: Write Hit in Modified State ---");
    prev_hits = stat_hits;
    do_proc_write(32'h1000_0000);
    check_test("Second write hit", stat_hits == prev_hits + 1);
    
    //--------------------------------------------------------------------------
    // Test 5: Snoop Read on Modified -> Shared + Flush
    //--------------------------------------------------------------------------
    $display("\n--- Test 5: Snoop Read on Modified -> Shared ---");
    do_bus_read_snoop(32'h1000_0000);
    check_test("Flush requested on snoop to modified line", flush_req == 1);
    check_test("HITM snoop result", snoop_out == SNOOP_HITM);
    
    //--------------------------------------------------------------------------
    // Test 6: Write Hit in Shared -> Modified + BusUpgr
    //--------------------------------------------------------------------------
    $display("\n--- Test 6: Write in Shared -> Modified (Upgrade) ---");
    // First get line to shared state
    reset_dut();
    do_proc_read(32'h2000_0000, SNOOP_HIT);  // Read with others having copy
    do_proc_write(32'h2000_0000);  // Write in shared
    check_test("Bus upgrade requested", bus_upgr_req == 1);
    
    //--------------------------------------------------------------------------
    // Test 7: Multiple Addresses (Test Set Indexing)
    //--------------------------------------------------------------------------
    $display("\n--- Test 7: Multiple Addresses ---");
    reset_dut();
    
    logic [ADDRESS_SIZE-1:0] test_addrs [4];
    test_addrs[0] = 32'h0000_1000;
    test_addrs[1] = 32'h0000_2000;
    test_addrs[2] = 32'h0000_3000;
    test_addrs[3] = 32'h0000_4000;
    
    // Read all addresses (all misses)
    foreach (test_addrs[i]) begin
      do_proc_read(test_addrs[i], SNOOP_NOHIT);
    end
    
    check_test("Four read misses", stat_misses == 4);
    
    // Read all again (all hits)
    logic [COUNTER_SIZE-1:0] prev_miss = stat_misses;
    foreach (test_addrs[i]) begin
      do_proc_read(test_addrs[i], SNOOP_NOHIT);
    end
    
    check_test("Four read hits (no new misses)", stat_misses == prev_miss);
    
    //--------------------------------------------------------------------------
    // Test 8: PLRU Replacement (Fill all 8 ways)
    //--------------------------------------------------------------------------
    $display("\n--- Test 8: PLRU Replacement Test ---");
    reset_dut();
    
    // Generate 8 addresses that map to same set but different tags
    logic [ADDRESS_SIZE-1:0] same_set_addrs [9];
    logic [INDEX_SIZE-1:0] target_set = 15'h1234;
    
    for (int i = 0; i < 9; i++) begin
      same_set_addrs[i] = {11'(i), target_set, 6'h00};
    end
    
    // Fill all 8 ways
    for (int i = 0; i < 8; i++) begin
      do_proc_read(same_set_addrs[i], SNOOP_NOHIT);
    end
    
    check_test("8 ways filled (8 misses)", stat_misses == 8);
    
    // Access 9th address - should evict one
    do_proc_read(same_set_addrs[8], SNOOP_NOHIT);
    check_test("9th access causes eviction", stat_misses == 9);
    
    //--------------------------------------------------------------------------
    // Test 9: Coherence - Invalidation on BusRdX
    //--------------------------------------------------------------------------
    $display("\n--- Test 9: Coherence Invalidation ---");
    reset_dut();
    
    // Get line in shared state
    do_proc_read(32'h5000_0000, SNOOP_HIT);
    
    // Another cache does BusRdX - should invalidate
    operation = OP_SNOOP_RWIM;
    addr_in = 32'h5000_0000;
    bus_readx_snoop = 1;
    @(posedge clk);
    wait_complete();
    bus_readx_snoop = 0;
    
    check_test("Snoop result on invalidation", snoop_out == SNOOP_NOHIT);
    
    //--------------------------------------------------------------------------
    // Test 10: Stress Test - Random Operations
    //--------------------------------------------------------------------------
    $display("\n--- Test 10: Random Operation Stress Test ---");
    reset_dut();
    
    for (int i = 0; i < 100; i++) begin
      logic [ADDRESS_SIZE-1:0] rand_addr;
      int rand_op;
      
      rand_addr = $urandom();
      rand_op = $urandom_range(0, 1);
      
      if (rand_op == 0) begin
        do_proc_read(rand_addr, SNOOP_NOHIT);
      end else begin
        do_proc_write(rand_addr);
      end
      
      if (i % 20 == 0) begin
        $display("  Completed %0d random operations", i);
      end
    end
    
    display_stats();
    check_test("Completed 100 random operations", 
               stat_reads + stat_writes == 100);
    
    //--------------------------------------------------------------------------
    // Test 11: Cache Clear Operation
    //--------------------------------------------------------------------------
    $display("\n--- Test 11: Cache Clear ---");
    operation = OP_CLEAR_CACHE;
    @(posedge clk);
    wait_complete();
    
    check_test("Counters cleared", 
               stat_reads == 0 && stat_writes == 0 && 
               stat_hits == 0 && stat_misses == 0);
    
    //--------------------------------------------------------------------------
    // Test 12: Sequential Access Pattern (Locality Test)
    //--------------------------------------------------------------------------
    $display("\n--- Test 12: Sequential Access Pattern ---");
    reset_dut();
    
    logic [ADDRESS_SIZE-1:0] base_addr = 32'h1000_0000;
    
    // First pass - all misses
    for (int i = 0; i < 16; i++) begin
      do_proc_read(base_addr + (i << 6), SNOOP_NOHIT);  // Shift by 6 for cache line
    end
    
    logic [COUNTER_SIZE-1:0] first_pass_misses = stat_misses;
    
    // Second pass - should all hit
    for (int i = 0; i < 16; i++) begin
      do_proc_read(base_addr + (i << 6), SNOOP_NOHIT);
    end
    
    check_test("Second pass has temporal locality (same miss count)", 
               stat_misses == first_pass_misses);
    
    //--------------------------------------------------------------------------
    // Test Summary
    //--------------------------------------------------------------------------
    $display("\n================================================================================");
    $display("Test Summary");
    $display("================================================================================");
    $display("Total Tests: %0d", test_count);
    $display("Passed:      %0d", pass_count);
    $display("Failed:      %0d", fail_count);
    if (test_count > 0) begin
      $display("Pass Rate:   %.1f%%", (pass_count * 100.0) / test_count);
    end
    $display("================================================================================");
    
    if (fail_count == 0) begin
      $display("*** ALL TESTS PASSED ***");
    end else begin
      $display("*** SOME TESTS FAILED ***");
    end
    
    $display("\nFinal Cache Statistics:");
    display_stats();
    
    $finish;
  end
  
  //============================================================================
  // Timeout Watchdog
  //============================================================================
  
  initial begin
    #100000;  // 100 microseconds timeout
    $display("\n*** ERROR: Simulation timeout ***");
    $finish;
  end
  
endmodule : tb_L2CacheController
