--Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
--Copyright 2022-2025 Advanced Micro Devices, Inc. All Rights Reserved.
----------------------------------------------------------------------------------
--Tool Version: Vivado v.2025.1 (win64) Build 6140274 Thu May 22 00:12:29 MDT 2025
--Date        : Tue Dec 22 22:51:22 2026
--Host        : DESKTOP-9E8EHUT running 64-bit major release  (build 9200)
--Command     : generate_target system_wrapper.bd
--Design      : system_wrapper
--Purpose     : IP block netlist
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VCOMPONENTS.ALL;
entity system_wrapper is
  port (
    btn : in STD_LOGIC_VECTOR ( 3 downto 0 );
    clk100 : in STD_LOGIC;
    led : out STD_LOGIC_VECTOR ( 3 downto 0 );
    reset_n : in STD_LOGIC;
    uart_rx : in STD_LOGIC;
    uart_tx : out STD_LOGIC
  );
end system_wrapper;

architecture STRUCTURE of system_wrapper is
  component system is
  port (
    clk100 : in STD_LOGIC;
    reset_n : in STD_LOGIC;
    btn : in STD_LOGIC_VECTOR ( 3 downto 0 );
    led : out STD_LOGIC_VECTOR ( 3 downto 0 );
    uart_rx : in STD_LOGIC;
    uart_tx : out STD_LOGIC
  );
  end component system;
begin
system_i: component system
     port map (
      btn(3 downto 0) => btn(3 downto 0),
      clk100 => clk100,
      led(3 downto 0) => led(3 downto 0),
      reset_n => reset_n,
      uart_rx => uart_rx,
      uart_tx => uart_tx
    );
end STRUCTURE;
