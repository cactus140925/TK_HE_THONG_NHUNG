library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_stopwatch is end;
architecture sim of tb_stopwatch is
  signal clk, rstn : std_logic := '0';
  signal btn, led, strobe : std_logic_vector(3 downto 0) := x"0";
  signal aw, ar : std_logic_vector(11 downto 0) := x"000";
  signal wd, rd : std_logic_vector(31 downto 0) := (others => '0');
  signal av, ady, wv, wdy, bv, br, arv, ardy, rv, rr : std_logic := '0';
  signal bresp, rresp : std_logic_vector(1 downto 0);
begin
  clk <= not clk after 5 ns;
  dut: entity work.stopwatch_ip
    generic map(TICK_CYCLES=>10, FILTER_CYCLES=>4)
    port map(clk,rstn,aw,"000",av,ady,wd,strobe,wv,wdy,bresp,bv,br,
             ar,"000",arv,ardy,rd,rresp,rv,rr,btn,led);

  process
    procedure cycles(n:positive:=1) is
    begin
      for i in 1 to n loop wait until rising_edge(clk); end loop;
      wait for 1 ns;
    end;
    procedure write_reg(value:natural; skew:integer:=0; addr:natural:=0;
                        lanes:natural:=15) is
    begin
      aw <= std_logic_vector(to_unsigned(addr,12));
      wd <= std_logic_vector(to_unsigned(value,32));
      strobe <= std_logic_vector(to_unsigned(lanes,4));
      assert ady='1' and wdy='1' severity failure;
      if skew >= 0 then av <= '1'; end if;
      if skew <= 0 then wv <= '1'; end if;
      cycles;
      av <= '0'; wv <= '0';
      if skew /= 0 then
        cycles(2);
        assert bv='0' severity failure;
        if skew>0 then wv<='1'; else av<='1'; end if;
        cycles;
        av<='0'; wv<='0';
      end if;
      cycles;
      assert bv='1' and ady='0' and wdy='0' severity failure;
      if addr=0 then assert bresp="00" severity failure;
      else assert bresp="10" severity failure; end if;
      cycles(2);
      assert bv='1' severity failure;
      br<='1'; cycles; br<='0';
    end;
    procedure read_reg(addr:natural; expected:natural; error:boolean:=false) is
      variable saved:std_logic_vector(31 downto 0);
    begin
      assert ardy='1' severity failure;
      ar<=std_logic_vector(to_unsigned(addr,12)); arv<='1';
      cycles; arv<='0';
      assert rv='1' severity failure;
      if error then assert rresp="10" severity failure;
      else assert rresp="00" severity failure; end if;
      assert unsigned(rd)=expected report "Offset " & integer'image(addr) &
        " got " & to_hstring(rd) & " expected " & integer'image(expected) severity failure;
      saved:=rd;
      cycles(12);
      assert rv='1' and rd=saved and ardy='0' severity failure;
      rr<='1'; cycles; rr<='0';
    end;
    variable origin:time;
    procedure at_count(cs:natural) is
    begin
      wait for origin+cs*100 ns-now;
      read_reg(4,cs);
    end;
  begin
    cycles(3); rstn<='1'; cycles;
    read_reg(16,16#53573031#); read_reg(12,2);
    read_reg(0,0); read_reg(20,0,true);
    write_reg(1,0,4); write_reg(1,0,0,14);
    btn<=x"1"; cycles(3); btn<=x"0"; cycles(10);
    assert led=x"2" severity failure;
    write_reg(1,1); cycles(33);
    write_reg(2,-1); read_reg(4,4);
    write_reg(4); read_reg(8,4); read_reg(12,65542);
    write_reg(3); assert led=x"6" severity failure;
    write_reg(15); read_reg(12,2);
    btn<=x"1"; cycles(12); assert led=x"1" severity failure;
    btn<=x"0"; cycles(30);
    btn<=x"4"; cycles(40); read_reg(12,65536+64+5);
    btn<=x"0"; cycles(15); read_reg(8,4);
    btn<=x"2"; cycles(12); assert led=x"6" severity failure;
    btn<=x"8"; cycles(12); btn<=x"0"; cycles(12);
    read_reg(4,0); read_reg(8,0); read_reg(12,2);
    -- Stop after 7 active cycles, resume with the saved fraction.
    write_reg(1); cycles(3); write_reg(2);
    read_reg(4,0);
    write_reg(1); read_reg(4,1);
    write_reg(8);
    report "PASS AXI skew, strobes, stalls, invalid offsets, buttons and lap";
    write_reg(1); origin:=now-30 ns;
    at_count(99); at_count(5999); at_count(6001);
    at_count(599999);
    assert led=x"9" severity failure;
    read_reg(4,0); -- 14 cycles after 599999, now 0
    write_reg(8); read_reg(12,2);
    report "PASS 00:00.99, 00:59.99, 01:00.01 and 99:59.99 rollover";
    finish;
  end process;
end;
