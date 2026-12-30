library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity stopwatch_ip is
  generic (
    TICK_CYCLES : positive := 1000000; -- 10 ms at 100 MHz
    FILTER_CYCLES : positive := 1000000
  );
  port (
    s_axi_aclk    : in std_logic;
    s_axi_aresetn : in std_logic;
    s_axi_awaddr  : in std_logic_vector(11 downto 0);
    s_axi_awprot  : in std_logic_vector(2 downto 0);
    s_axi_awvalid : in std_logic;
    s_axi_awready : out std_logic;
    s_axi_wdata   : in std_logic_vector(31 downto 0);
    s_axi_wstrb   : in std_logic_vector(3 downto 0);
    s_axi_wvalid  : in std_logic;
    s_axi_wready  : out std_logic;
    s_axi_bresp   : out std_logic_vector(1 downto 0);
    s_axi_bvalid  : out std_logic;
    s_axi_bready  : in std_logic;
    s_axi_araddr  : in std_logic_vector(11 downto 0);
    s_axi_arprot  : in std_logic_vector(2 downto 0);
    s_axi_arvalid : in std_logic;
    s_axi_arready : out std_logic;
    s_axi_rdata   : out std_logic_vector(31 downto 0);
    s_axi_rresp   : out std_logic_vector(1 downto 0);
    s_axi_rvalid  : out std_logic;
    s_axi_rready  : in std_logic;
    btn : in std_logic_vector(3 downto 0);
    led : out std_logic_vector(3 downto 0)
  );
  attribute X_INTERFACE_INFO : string;
  attribute X_INTERFACE_PARAMETER : string;
  attribute X_INTERFACE_INFO of s_axi_aclk : signal is "xilinx.com:signal:clock:1.0 S_AXI_ACLK CLK";
  attribute X_INTERFACE_PARAMETER of s_axi_aclk : signal is
    "XIL_INTERFACENAME S_AXI_ACLK, ASSOCIATED_BUSIF S_AXI, ASSOCIATED_RESET s_axi_aresetn";
  attribute X_INTERFACE_INFO of s_axi_aresetn : signal is "xilinx.com:signal:reset:1.0 S_AXI_ARESETN RST";
  attribute X_INTERFACE_PARAMETER of s_axi_aresetn : signal is
    "XIL_INTERFACENAME S_AXI_ARESETN, POLARITY ACTIVE_LOW";
  attribute X_INTERFACE_INFO of s_axi_awaddr : signal is "xilinx.com:interface:aximm:1.0 S_AXI AWADDR";
  attribute X_INTERFACE_INFO of s_axi_awprot : signal is "xilinx.com:interface:aximm:1.0 S_AXI AWPROT";
  attribute X_INTERFACE_INFO of s_axi_awvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI AWVALID";
  attribute X_INTERFACE_INFO of s_axi_awready : signal is "xilinx.com:interface:aximm:1.0 S_AXI AWREADY";
  attribute X_INTERFACE_INFO of s_axi_wdata : signal is "xilinx.com:interface:aximm:1.0 S_AXI WDATA";
  attribute X_INTERFACE_INFO of s_axi_wstrb : signal is "xilinx.com:interface:aximm:1.0 S_AXI WSTRB";
  attribute X_INTERFACE_INFO of s_axi_wvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI WVALID";
  attribute X_INTERFACE_INFO of s_axi_wready : signal is "xilinx.com:interface:aximm:1.0 S_AXI WREADY";
  attribute X_INTERFACE_INFO of s_axi_bresp : signal is "xilinx.com:interface:aximm:1.0 S_AXI BRESP";
  attribute X_INTERFACE_INFO of s_axi_bvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI BVALID";
  attribute X_INTERFACE_INFO of s_axi_bready : signal is "xilinx.com:interface:aximm:1.0 S_AXI BREADY";
  attribute X_INTERFACE_INFO of s_axi_araddr : signal is "xilinx.com:interface:aximm:1.0 S_AXI ARADDR";
  attribute X_INTERFACE_INFO of s_axi_arprot : signal is "xilinx.com:interface:aximm:1.0 S_AXI ARPROT";
  attribute X_INTERFACE_INFO of s_axi_arvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI ARVALID";
  attribute X_INTERFACE_INFO of s_axi_arready : signal is "xilinx.com:interface:aximm:1.0 S_AXI ARREADY";
  attribute X_INTERFACE_INFO of s_axi_rdata : signal is "xilinx.com:interface:aximm:1.0 S_AXI RDATA";
  attribute X_INTERFACE_INFO of s_axi_rresp : signal is "xilinx.com:interface:aximm:1.0 S_AXI RRESP";
  attribute X_INTERFACE_INFO of s_axi_rvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI RVALID";
  attribute X_INTERFACE_INFO of s_axi_rready : signal is "xilinx.com:interface:aximm:1.0 S_AXI RREADY";
  attribute X_INTERFACE_PARAMETER of s_axi_awaddr : signal is
    "XIL_INTERFACENAME S_AXI, PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 12";
end entity;

architecture rtl of stopwatch_ip is
  subtype mask_t is std_logic_vector(3 downto 0);
  type counts_t is array (0 to 3) of natural range 0 to FILTER_CYCLES-1;
  signal counts : counts_t;
  signal meta, synced, stable, presses, flags : mask_t;
  attribute ASYNC_REG : string;
  attribute ASYNC_REG of meta, synced : signal is "TRUE";
  signal elapsed, lap : natural range 0 to 599999;
  signal phase : natural range 0 to TICK_CYCLES-1;
  signal running, lap_valid, wrapped : std_logic;
  signal lap_sequence : unsigned(15 downto 0);
  signal have_addr, have_data, bvalid, rvalid : std_logic;
  signal address : std_logic_vector(11 downto 0);
  signal command : mask_t;
  signal bresp, rresp : std_logic_vector(1 downto 0);
  signal rdata : std_logic_vector(31 downto 0);
begin
  flags <= wrapped & lap_valid & (not running) & running;
  led <= flags;
  s_axi_awready <= s_axi_aresetn and not have_addr and not bvalid;
  s_axi_wready <= s_axi_aresetn and not have_data and not bvalid;
  s_axi_arready <= s_axi_aresetn and not rvalid;
  s_axi_bvalid <= bvalid;
  s_axi_bresp <= bresp;
  s_axi_rvalid <= rvalid;
  s_axi_rdata <= rdata;
  s_axi_rresp <= rresp;

  debounce : process(s_axi_aclk)
  begin
    if rising_edge(s_axi_aclk) then
      presses <= (others => '0');
      if s_axi_aresetn = '0' then
        meta <= (others => '0');
        synced <= (others => '0');
        stable <= (others => '0');
        counts <= (others => 0);
      else
        meta <= btn;
        synced <= meta;
        for i in 0 to 3 loop
          if synced(i) = stable(i) then
            counts(i) <= 0;
          elsif counts(i) = FILTER_CYCLES-1 then
            counts(i) <= 0;
            stable(i) <= synced(i);
            presses(i) <= synced(i); -- one pulse on rising edge only
          else
            counts(i) <= counts(i)+1;
          end if;
        end loop;
      end if;
    end if;
  end process;

  -- One independent slot for each write channel. Commit exactly once.
  bus_access : process(s_axi_aclk)
  begin
    if rising_edge(s_axi_aclk) then
      if s_axi_aresetn = '0' then
        have_addr <= '0';
        have_data <= '0';
        bvalid <= '0';
        rvalid <= '0';
        bresp <= "00";
        rresp <= "00";
        rdata <= (others => '0');
        address <= (others => '0');
        command <= (others => '0');
      else
        if bvalid = '1' then
          if s_axi_bready = '1' then bvalid <= '0'; end if;
        elsif have_addr = '1' and have_data = '1' then
          have_addr <= '0';
          have_data <= '0';
          bvalid <= '1';
          if address = x"000" then bresp <= "00"; else bresp <= "10"; end if;
        else
          if have_addr = '0' and s_axi_awvalid = '1' then
            address <= s_axi_awaddr;
            have_addr <= '1';
          end if;
          if have_data = '0' and s_axi_wvalid = '1' then
            have_data <= '1';
            if s_axi_wstrb(0) = '1' then
              command <= s_axi_wdata(3 downto 0);
            else
              command <= (others => '0');
            end if;
          end if;
        end if;

        if rvalid = '1' then
          if s_axi_rready = '1' then rvalid <= '0'; end if;
        elsif s_axi_arvalid = '1' then
          rvalid <= '1';
          rresp <= "00";
          rdata <= (others => '0');
          case s_axi_araddr is
            when x"000" => null;
            when x"004" => rdata <= std_logic_vector(to_unsigned(elapsed,32));
            when x"008" => rdata <= std_logic_vector(to_unsigned(lap,32));
            when x"00C" =>
              rdata(3 downto 0) <= flags;
              rdata(7 downto 4) <= stable;
              rdata(31 downto 16) <= std_logic_vector(lap_sequence);
            when x"010" => rdata <= x"53573031"; -- SW01
            when others => rresp <= "10";
          end case;
        end if;
      end if;
    end if;
  end process;

  timekeeper : process(s_axi_aclk)
    variable events : mask_t;
  begin
    if rising_edge(s_axi_aclk) then
      events := presses;
      if have_addr = '1' and have_data = '1' and address = x"000" then
        events := events or command;
      end if;
      if s_axi_aresetn = '0' or events(3) = '1' then
        elapsed <= 0;
        phase <= 0;
        running <= '0';
        lap <= 0;
        lap_valid <= '0';
        lap_sequence <= (others => '0');
        wrapped <= '0';
      else
        -- Lap samples the value immediately before this edge.
        if events(2) = '1' then
          lap <= elapsed;
          lap_valid <= '1';
          lap_sequence <= lap_sequence+1;
        end if;
        if events(1) = '1' then
          running <= '0'; -- freeze fractional phase too
        else
          if events(0) = '1' then running <= '1'; end if;
          if running = '1' then
            if phase = TICK_CYCLES-1 then
              phase <= 0;
              if elapsed = 599999 then
                elapsed <= 0;
                wrapped <= '1';
              else
                elapsed <= elapsed+1;
              end if;
            else
              phase <= phase+1;
            end if;
          end if;
        end if;
      end if;
    end if;
  end process;
end architecture;
