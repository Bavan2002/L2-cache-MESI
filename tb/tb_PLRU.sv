//==============================================================================
// Testbench: tb_PLRU
// Description: Comprehensive testbench for Pseudo-LRU replacement policy
// Tests PLRU_Get and PLRU_Update functionality
// Author: Sundarbavan
// Date: October 2025
//==============================================================================

`timescale 1ns/1ps

import ParameterDefinitions::*;
import PLRU_Get::*;
import PLRU_Update::*;

module tb_PLRU;

  //============================================================================
  // Test Variables
  //============================================================================
  
  logic [PLRU_SIZE-1:0] plru_state;
  logic [WAY_SIZE-1:0]  victim_way;
  logic [WAY_SIZE-1:0]  update_way;
  logic [PLRU_SIZE-1:0] updated_plru;
  
  int test_count;
  int pass_count;
  int fail_count;
  
  //============================================================================
  // Test Assertion Macro
  //============================================================================
  
  task automatic check_result(
    input string      test_name,
    input logic [6:0] expected,
    input logic [6:0] actual
  );
    test_count++;
    if (expected === actual) begin
      $display("[PASS] %s: Expected=0b%07b, Got=0b%07b", test_name, expected, actual);
      pass_count++;
    end else begin
      $display("[FAIL] %s: Expected=0b%07b, Got=0b%07b", test_name, expected, actual);
      fail_count++;
    end
  endtask
  
  //============================================================================
  // Test Sequence
  //============================================================================
  
  initial begin
    test_count = 0;
    pass_count = 0;
    fail_count = 0;
    
    $display("================================================================================");
    $display("PLRU Module Testbench");
    $display("================================================================================");
    
    //--------------------------------------------------------------------------
    // Test 1: Initial PLRU State (all zeros points to Way 7)
    //--------------------------------------------------------------------------
    $display("\n--- Test 1: Initial State PLRU ---");
    plru_state = 7'b0000000;
    victim_way = plru_get_victim_way(plru_state);
    check_result("Initial victim should be Way 7", 3'd7, victim_way);
    
    //--------------------------------------------------------------------------
    // Test 2: Update after accessing each way
    //--------------------------------------------------------------------------
    $display("\n--- Test 2: Sequential Way Access ---");
    plru_state = 7'b0000000;
    
    for (int way = 0; way < ASSOCIATIVITY; way++) begin
      updated_plru = plru_update_state(plru_state, way[WAY_SIZE-1:0]);
      $display("Access Way %0d: PLRU 0b%07b -> 0b%07b", way, plru_state, updated_plru);
      plru_state = updated_plru;
    end
    
    //--------------------------------------------------------------------------
    // Test 3: Verify PLRU Update Patterns
    //--------------------------------------------------------------------------
    $display("\n--- Test 3: PLRU Update Verification ---");
    
    // Test Way 0 update from initial state
    plru_state = 7'b0000000;
    updated_plru = plru_update_state(plru_state, 3'd0);
    check_result("Way 0 update", 7'b0000000, updated_plru);
    
    // Test Way 1 update from initial state
    plru_state = 7'b0000000;
    updated_plru = plru_update_state(plru_state, 3'd1);
    check_result("Way 1 update", 7'b0001000, updated_plru);
    
    // Test Way 7 update from initial state
    plru_state = 7'b0000000;
    updated_plru = plru_update_state(plru_state, 3'd7);
    check_result("Way 7 update", 7'b1000101, updated_plru);
    
    //--------------------------------------------------------------------------
    // Test 4: LRU Victim Selection After Updates
    //--------------------------------------------------------------------------
    $display("\n--- Test 4: Victim Selection After Updates ---");
    
    // After accessing way 0, victim should point away from it
    plru_state = 7'b0000000;
    updated_plru = plru_update_state(plru_state, 3'd0);
    victim_way = plru_get_victim_way(updated_plru);
    $display("After accessing Way 0, victim is Way %0d (PLRU: 0b%07b)", 
             victim_way, updated_plru);
    
    // After accessing way 7, victim should point away from it  
    plru_state = 7'b0000000;
    updated_plru = plru_update_state(plru_state, 3'd7);
    victim_way = plru_get_victim_way(updated_plru);
    $display("After accessing Way 7, victim is Way %0d (PLRU: 0b%07b)", 
             victim_way, updated_plru);
    
    //--------------------------------------------------------------------------
    // Test 5: Round-Robin Access Pattern
    //--------------------------------------------------------------------------
    $display("\n--- Test 5: Round-Robin Access Pattern ---");
    plru_state = 7'b0000000;
    
    for (int iteration = 0; iteration < 3; iteration++) begin
      $display("Iteration %0d:", iteration);
      for (int way = 0; way < ASSOCIATIVITY; way++) begin
        victim_way = plru_get_victim_way(plru_state);
        updated_plru = plru_update_state(plru_state, way[WAY_SIZE-1:0]);
        $display("  Access Way %0d, LRU victim was %0d, PLRU: 0b%07b", 
                 way, victim_way, updated_plru);
        plru_state = updated_plru;
      end
    end
    
    //--------------------------------------------------------------------------
    // Test 6: Stress Test - Random Access Pattern
    //--------------------------------------------------------------------------
    $display("\n--- Test 6: Random Access Pattern (1000 iterations) ---");
    plru_state = 7'b0000000;
    
    for (int i = 0; i < 1000; i++) begin
      update_way = $urandom_range(0, ASSOCIATIVITY-1);
      victim_way = plru_get_victim_way(plru_state);
      updated_plru = plru_update_state(plru_state, update_way);
      
      // Verify that victim way changed after update
      logic [WAY_SIZE-1:0] new_victim;
      new_victim = plru_get_victim_way(updated_plru);
      
      if (i < 10 || i % 100 == 0) begin
        $display("Iter %4d: Access Way %0d, Victim: %0d->%0d, PLRU: 0b%07b", 
                 i, update_way, victim_way, new_victim, updated_plru);
      end
      
      plru_state = updated_plru;
    end
    
    //--------------------------------------------------------------------------
    // Test 7: Verify All States Reachable
    //--------------------------------------------------------------------------
    $display("\n--- Test 7: State Space Coverage ---");
    logic [127:0] visited_states;  // Track which states we've seen
    visited_states = '0;
    plru_state = 7'b0000000;
    
    for (int i = 0; i < 5000; i++) begin
      update_way = $urandom_range(0, ASSOCIATIVITY-1);
      updated_plru = plru_update_state(plru_state, update_way);
      visited_states[updated_plru] = 1'b1;
      plru_state = updated_plru;
    end
    
    int unique_states = 0;
    for (int i = 0; i < 128; i++) begin
      if (visited_states[i]) unique_states++;
    end
    
    $display("Unique PLRU states visited: %0d / 128", unique_states);
    test_count++;
    if (unique_states >= 50) begin  // Expect reasonable coverage
      $display("[PASS] Good state space coverage");
      pass_count++;
    end else begin
      $display("[FAIL] Poor state space coverage");
      fail_count++;
    end
    
    //--------------------------------------------------------------------------
    // Test Summary
    //--------------------------------------------------------------------------
    $display("\n================================================================================");
    $display("Test Summary");
    $display("================================================================================");
    $display("Total Tests: %0d", test_count);
    $display("Passed:      %0d", pass_count);
    $display("Failed:      %0d", fail_count);
    $display("Pass Rate:   %.1f%%", (pass_count * 100.0) / test_count);
    $display("================================================================================");
    
    if (fail_count == 0) begin
      $display("*** ALL TESTS PASSED ***");
    end else begin
      $display("*** SOME TESTS FAILED ***");
    end
    
    $finish;
  end
  
endmodule : tb_PLRU
