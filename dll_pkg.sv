// ASA Data Link Layer - shared constants, types and helper functions.
// Source: ASA Transceiver Specification v2.0, chapter 5 (pp. 162-194).
// Register addresses below are PLACEHOLDERS: chapter 3 (register map) was not part
// of the supplied pages. Replace the A_* / DOM_* values with the real map.
package dll_pkg;

  // ---------------- sizing (parameters of the implementation) ----------------
  localparam int N_DLP       = 64;    // DLP_TX / DLP_RX ports (spec: up to 64)
  localparam int N_LINES     = 16;    // Mapper table lines implemented
  localparam int CNT_W       = 16;    // Mapper counter width (spec register 3.3.8)
  localparam int MAX_PAYLOAD = 638;   // largest slot (Dn_P2P)
  localparam int MAX_CONT    = 644;   // 6-byte header + 638-byte payload
  localparam int BUF_AW      = 10;    // address width of a container buffer
  localparam int OAM_BYTES   = 188;   // OAM_frame size (5.6.1.1)
  localparam int OAM_HDR     = 24;    // OAM frame header (Table 5-2)
  localparam int RESP_DEPTH  = 64;    // OAM response FIFO entries (6-byte CADs)
  localparam int CMD_DEPTH   = 32;    // OAM root command FIFO entries
  localparam int LA_DEPTH    = 256;   // LongAtom buffer entries (spec worst case 31*27=837)

  // Root node address. Self-Announce is sent to targetID 1 (5.5.4.2), so the root
  // is addressed as node 1; nodeID 0 means "not yet enumerated".
  localparam logic [4:0] ROOT_NODE_ID = 5'd1;

  // Light Sleep timing constants (5.8.3.1), in PTB tics
  localparam int PH1G_TIME  = 820;
  localparam int PHSGX_TIME = 6844;

  // ---------------- slot sizes (5.6.1.1) ----------------
  typedef enum logic [3:0] {
    SZ_DN_P2P     = 4'd0, SZ_DN_P2P_SEC = 4'd1,
    SZ_DN_MC      = 4'd2, SZ_DN_MC_SEC  = 4'd3,
    SZ_UP_P2P     = 4'd4, SZ_UP_P2P_SEC = 4'd5,
    SZ_UP_MC      = 4'd6, SZ_UP_MC_SEC  = 4'd7,
    SZ_OAM        = 4'd8
  } size_e;

  function automatic logic [9:0] size_bytes(input size_e s);
    case (s)
      SZ_DN_P2P:     return 10'd638;
      SZ_DN_P2P_SEC: return 10'd620;
      SZ_DN_MC:      return 10'd636;
      SZ_DN_MC_SEC:  return 10'd618;
      SZ_UP_P2P:     return 10'd208;
      SZ_UP_P2P_SEC: return 10'd190;
      SZ_UP_MC:      return 10'd206;
      SZ_UP_MC_SEC:  return 10'd188;
      default:       return 10'd188;   // SZ_OAM
    endcase
  endfunction

  // ---------------- DLP primitive kinds ----------------
  typedef enum logic [1:0] { K_DATA = 2'd0, K_OAM = 2'd1, K_FWD = 2'd2, K_YIELD = 2'd3 } tx_kind_e;
  typedef enum logic [1:0] { RK_DATA = 2'd0, RK_FWD = 2'd1, RK_OAM = 2'd2 } rx_kind_e;
  typedef enum logic [1:0] { ST_GOOD = 2'd0, ST_DUP = 2'd1, ST_MISS = 2'd2 } dll_stat_e;

  // ---------------- OAM command codes (Table 5-4) ----------------
  localparam logic [6:0] CMD_READ = 7'd1,  CMD_RETURN = 7'd2,  CMD_READERR = 7'd3,
                         CMD_WRITE = 7'd4, CMD_WRITEACK = 7'd5, CMD_STARTENUM = 7'd6,
                         CMD_LONGATOM = 7'd7, CMD_LONGATOMCLOSE = 7'd8, CMD_STARTTDD = 7'd9,
                         CMD_LSANNOUNCE = 7'd10, CMD_LSCONFIRM = 7'd11, CMD_LSDENY = 7'd12,
                         CMD_LSSLEEP = 7'd13, CMD_KEYEX_REQ = 7'd124, CMD_KEYEX_RSP = 7'd125;

  // OAMerror field values (Table 5-2)
  localparam logic [2:0] OE_NONE = 3'd0, OE_DUP_ID = 3'd1, OE_MISS_ID = 3'd2,
                         OE_HDR_DEC = 3'd3, OE_CAD_DEC = 3'd4;

  // WriteAck return codes (5.5.3.5) and ReadError codes (5.5.3.3)
  localparam logic [7:0] WA_OK = 8'h01, WA_FAIL = 8'h02, WA_RO = 8'h04,
                         WA_AUTH = 8'h06, WA_NOADDR = 8'h08;
  localparam logic [7:0] RE_NOADDR = 8'h00, RE_DENIED = 8'h01;

  // Register bus status
  localparam logic [1:0] RS_OK = 2'd0, RS_NOADDR = 2'd1, RS_DENIED = 2'd2;

  // ---------------- register map (PLACEHOLDER addresses) ----------------
  localparam logic [2:0] DOM_DLL = 3'd0;   // DLL registers
  localparam logic [2:0] DOM_TXP = 3'd4;   // per DLP_TX registers (ASEP side)
  localparam logic [2:0] DOM_RXP = 3'd5;   // per DLP_RX registers

  localparam logic [14:0] A_NODE_ID = 15'h0001, A_DLLCFG1 = 15'h0002, A_DLLCFG2 = 15'h0003,
                          A_VENDOR = 15'h0004, A_DEVICE = 15'h0005, A_CNT = 15'h0008,
                          A_CNT_MIN = 15'h0009, A_CNT_MAX = 15'h000A,
                          A_LINE_MIN = 15'h000B, A_LINE_MAX = 15'h000C,
                          A_CNT_2210 = 15'h0010,  // [15:8] undecodable hdr, [7:0] duplicate pkt
                          A_CNT_2211 = 15'h0011,  // [15:8] missing pkt
                          A_CNT_2147 = 15'h0012,  // [15:8] DemuxTable1 miss, [7:0] DemuxTable2 miss
                          A_OAMERR   = 15'h0013,  // sticky OAM events, write-1-to-clear
                          A_OAM_DEFTGT = 15'h0018; // target of empty root OAM frames
  // DLLconfig1 bit fields (placeholder)
  localparam int CFG1_ROOT = 0, CFG1_SEC = 1, CFG1_DOWN = 2;
  // Table windows: addr[14:8] selects the window
  localparam logic [6:0] W_MAP = 7'd1;   // 0x0100 + 4*line + word (0 mask,1 cmp,2 dlp id)
  localparam logic [6:0] W_DMX1 = 7'd2;  // 0x0200 + index   {valid, nodeID[4:0], streamID[5:0]}
  localparam logic [6:0] W_DMX2 = 7'd3;  // 0x0300 + target  {valid, dlpRxID[5:0]}
  // Per-DLP registers (domains 4 and 5)
  localparam logic [14:0] P_TGT0 = 15'd0, P_TGT1 = 15'd1, P_TGT2 = 15'd2, P_TGT3 = 15'd3,
                          P_STYPE = 15'd4,  // 0 unused, 1 data, 2 forward data, 3 return OAM
                          P_PID = 15'd5;    // full packet ID (3.5.1.1)

  // ---------------- command entries (root OAM command FIFO) ----------------
  typedef struct packed {
    logic [4:0]  target;
    logic        nd;        // Node-Discover frame (extended header)
    logic [4:0]  tgt1;      // near-side nodeID for Node-Discover
    logic [3:0]  len;       // CAD length in bytes (1..12)
    logic [95:0] cad;       // CAD bytes, byte 0 in [7:0]
  } cmd_t;
  localparam int CMD_W = $bits(cmd_t);

  // ---------------- CAD builder (6 bytes, byte 0 in [7:0]) ----------------
  //  byte0 = {1'b0, cmd}   byte1 = {domain[2:0], dlp[5:1]}   byte2 = {dlp[0], addr[14:8]}
  //  byte3 = addr[7:0]     byte4 = value[15:8]               byte5 = value[7:0]
  function automatic logic [47:0] mk_cad(input logic [6:0] cmd, input logic [2:0] dom,
                                         input logic [5:0] dlp, input logic [14:0] addr,
                                         input logic [15:0] val);
    return {val[7:0], val[15:8], addr[7:0], dlp[0], addr[14:8], dom, dlp[5:1], 1'b0, cmd};
  endfunction

endpackage
