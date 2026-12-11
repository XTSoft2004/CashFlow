import 'package:flutter/foundation.dart';

@immutable
class BankInfo {
  const BankInfo({
    required this.code,
    required this.shortName,
    required this.name,
    required this.bin,
    required this.assetPath,
  });

  final String code;
  final String shortName;
  final String name;
  final String bin;
  final String assetPath;
}

/// Directory of Vietnamese banks with bundled VietQR logo assets.
abstract final class BankCatalog {
  static const List<BankInfo> banks = [
    BankInfo(code: 'ICB', shortName: 'VietinBank', name: 'Ngân hàng TMCP Công thương Việt Nam', bin: '970415', assetPath: 'assets/banks/icb.png'),
    BankInfo(code: 'VCB', shortName: 'Vietcombank', name: 'Ngân hàng TMCP Ngoại Thương Việt Nam', bin: '970436', assetPath: 'assets/banks/vcb.png'),
    BankInfo(code: 'BIDV', shortName: 'BIDV', name: 'Ngân hàng TMCP Đầu tư và Phát triển Việt Nam', bin: '970418', assetPath: 'assets/banks/bidv.png'),
    BankInfo(code: 'VBA', shortName: 'Agribank', name: 'Ngân hàng Nông nghiệp và Phát triển Nông thôn Việt Nam', bin: '970405', assetPath: 'assets/banks/vba.png'),
    BankInfo(code: 'OCB', shortName: 'OCB', name: 'Ngân hàng TMCP Phương Đông', bin: '970448', assetPath: 'assets/banks/ocb.png'),
    BankInfo(code: 'MB', shortName: 'MBBank', name: 'Ngân hàng TMCP Quân đội', bin: '970422', assetPath: 'assets/banks/mb.png'),
    BankInfo(code: 'TCB', shortName: 'Techcombank', name: 'Ngân hàng TMCP Kỹ thương Việt Nam', bin: '970407', assetPath: 'assets/banks/tcb.png'),
    BankInfo(code: 'ACB', shortName: 'ACB', name: 'Ngân hàng TMCP Á Châu', bin: '970416', assetPath: 'assets/banks/acb.png'),
    BankInfo(code: 'VPB', shortName: 'VPBank', name: 'Ngân hàng TMCP Việt Nam Thịnh Vượng', bin: '970432', assetPath: 'assets/banks/vpb.png'),
    BankInfo(code: 'TPB', shortName: 'TPBank', name: 'Ngân hàng TMCP Tiên Phong', bin: '970423', assetPath: 'assets/banks/tpb.png'),
    BankInfo(code: 'STB', shortName: 'Sacombank', name: 'Ngân hàng TMCP Sài Gòn Tài Lộc', bin: '970403', assetPath: 'assets/banks/stb.png'),
    BankInfo(code: 'HDB', shortName: 'HDBank', name: 'Ngân hàng TMCP Phát triển Thành phố Hồ Chí Minh', bin: '970437', assetPath: 'assets/banks/hdb.png'),
    BankInfo(code: 'VCCB', shortName: 'VietCapitalBank', name: 'Ngân hàng TMCP Bản Việt', bin: '970454', assetPath: 'assets/banks/vccb.png'),
    BankInfo(code: 'SCB', shortName: 'SCB', name: 'Ngân hàng TMCP Sài Gòn', bin: '970429', assetPath: 'assets/banks/scb.png'),
    BankInfo(code: 'VIB', shortName: 'VIB', name: 'Ngân hàng TMCP Quốc tế Việt Nam', bin: '970441', assetPath: 'assets/banks/vib.png'),
    BankInfo(code: 'SHB', shortName: 'SHB', name: 'Ngân hàng TMCP Sài Gòn - Hà Nội', bin: '970443', assetPath: 'assets/banks/shb.png'),
    BankInfo(code: 'EIB', shortName: 'Eximbank', name: 'Ngân hàng TMCP Xuất Nhập khẩu Việt Nam', bin: '970431', assetPath: 'assets/banks/eib.png'),
    BankInfo(code: 'MSB', shortName: 'MSB', name: 'Ngân hàng TMCP Hàng Hải', bin: '970426', assetPath: 'assets/banks/msb.png'),
    BankInfo(code: 'CAKE', shortName: 'CAKE', name: 'TMCP Việt Nam Thịnh Vượng - Ngân hàng số CAKE by VPBank', bin: '546034', assetPath: 'assets/banks/cake.png'),
    BankInfo(code: 'Ubank', shortName: 'Ubank', name: 'TMCP Việt Nam Thịnh Vượng - Ngân hàng số Ubank by VPBank', bin: '546035', assetPath: 'assets/banks/ubank.png'),
    BankInfo(code: 'VTLMONEY', shortName: 'ViettelMoney', name: 'Tổng Công ty Dịch vụ số Viettel - Chi nhánh tập đoàn công nghiệp viễn thông Quân Đội', bin: '971005', assetPath: 'assets/banks/vtlmoney.png'),
    BankInfo(code: 'TIMO', shortName: 'Timo', name: 'Ngân hàng số Timo by Ban Viet Bank (Timo by Ban Viet Bank)', bin: '963388', assetPath: 'assets/banks/timo.png'),
    BankInfo(code: 'VNPTMONEY', shortName: 'VNPTMoney', name: 'Trung tâm dịch vụ tài chính số VNPT- Chi nhánh Tổng công ty truyền thông (VNPT Fintech)', bin: '971011', assetPath: 'assets/banks/vnptmoney.png'),
    BankInfo(code: 'SGICB', shortName: 'SaigonBank', name: 'Ngân hàng TMCP Sài Gòn Công Thương', bin: '970400', assetPath: 'assets/banks/sgicb.png'),
    BankInfo(code: 'BAB', shortName: 'BacABank', name: 'Ngân hàng TMCP Bắc Á', bin: '970409', assetPath: 'assets/banks/bab.png'),
    BankInfo(code: 'PVCB', shortName: 'PVcomBank', name: 'Ngân hàng TMCP Đại Chúng Việt Nam', bin: '970412', assetPath: 'assets/banks/pvcb.png'),
    BankInfo(code: 'PVDB', shortName: 'PVcomBank Pay', name: 'Ngân hàng số PVcomBank', bin: '971133', assetPath: 'assets/banks/pvdb.png'),
    BankInfo(code: 'momo', shortName: 'MoMo', name: 'CTCP Dịch Vụ Di Động Trực Tuyến', bin: '971025', assetPath: 'assets/banks/momo.png'),
    BankInfo(code: 'MBV', shortName: 'MBV', name: 'Ngân hàng TNHH MTV Việt Nam Hiện Đại', bin: '970414', assetPath: 'assets/banks/mbv.png'),
    BankInfo(code: 'NCB', shortName: 'NCB', name: 'Ngân hàng TMCP Quốc Dân', bin: '970419', assetPath: 'assets/banks/ncb.png'),
    BankInfo(code: 'SHBVN', shortName: 'ShinhanBank', name: 'Ngân hàng TNHH MTV Shinhan Việt Nam', bin: '970424', assetPath: 'assets/banks/shbvn.png'),
    BankInfo(code: 'ABB', shortName: 'ABBANK', name: 'Ngân hàng TMCP An Bình', bin: '970425', assetPath: 'assets/banks/abb.png'),
    BankInfo(code: 'VAB', shortName: 'VietABank', name: 'Ngân hàng TMCP Việt Á', bin: '970427', assetPath: 'assets/banks/vab.png'),
    BankInfo(code: 'NAB', shortName: 'NamABank', name: 'Ngân hàng TMCP Nam Á', bin: '970428', assetPath: 'assets/banks/nab.png'),
    BankInfo(code: 'PGB', shortName: 'PGBank', name: 'Ngân hàng TMCP Thịnh vượng và Phát triển', bin: '970430', assetPath: 'assets/banks/pgb.png'),
    BankInfo(code: 'VIETBANK', shortName: 'VietBank', name: 'Ngân hàng TMCP Việt Nam Thương Tín', bin: '970433', assetPath: 'assets/banks/vietbank.png'),
    BankInfo(code: 'BVB', shortName: 'BaoVietBank', name: 'Ngân hàng TMCP Bảo Việt', bin: '970438', assetPath: 'assets/banks/bvb.png'),
    BankInfo(code: 'SEAB', shortName: 'SeABank', name: 'Ngân hàng TMCP Đông Nam Á', bin: '970440', assetPath: 'assets/banks/seab.png'),
    BankInfo(code: 'COOPBANK', shortName: 'COOPBANK', name: 'Ngân hàng Hợp tác xã Việt Nam', bin: '970446', assetPath: 'assets/banks/coopbank.png'),
    BankInfo(code: 'LPB', shortName: 'LPBank', name: 'Ngân hàng TMCP Lộc Phát Việt Nam', bin: '970449', assetPath: 'assets/banks/lpb.png'),
    BankInfo(code: 'KLB', shortName: 'KienLongBank', name: 'Ngân hàng TMCP Kiên Long', bin: '970452', assetPath: 'assets/banks/klb.png'),
    BankInfo(code: 'KBank', shortName: 'KBank', name: 'Ngân hàng Đại chúng TNHH Kasikornbank', bin: '668888', assetPath: 'assets/banks/kbank.png'),
    BankInfo(code: 'KEBHANAHN', shortName: 'KEBHANAHN', name: 'Ngân hàng KEB Hana – Chi nhánh Hà Nội', bin: '970467', assetPath: 'assets/banks/kebhanahn.png'),
    BankInfo(code: 'CUBHCM', shortName: 'CUBHCM', name: 'Ngân hàng Cathay United Bank – Chi nhánh Hồ Chí Minh', bin: '168999', assetPath: 'assets/banks/cubhcm.png'),
    BankInfo(code: 'MAFC', shortName: 'MAFC', name: 'Công ty Tài chính TNHH MTV Mirae Asset (Việt Nam) ', bin: '977777', assetPath: 'assets/banks/mafc.png'),
    BankInfo(code: 'TNEX', shortName: 'TNEX', name: 'TNEX by MSB', bin: '963326', assetPath: 'assets/banks/tnex.png'),
    BankInfo(code: 'ZALOPAY', shortName: 'ZaloPay', name: 'Ví điện tử ZaloPay', bin: '971101', assetPath: 'assets/banks/zalopay.png'),
    BankInfo(code: 'BAOKIM', shortName: 'BaoKim', name: 'Công ty Cổ phần Thương mại Điện tử Bảo Kim', bin: '971022', assetPath: 'assets/banks/baokim.png'),
    BankInfo(code: 'KEBHANAHCM', shortName: 'KEBHanaHCM', name: 'Ngân hàng KEB Hana – Chi nhánh Thành phố Hồ Chí Minh', bin: '970466', assetPath: 'assets/banks/kebhanahcm.png'),
    BankInfo(code: 'VBSP', shortName: 'VBSP', name: 'Ngân hàng Chính sách Xã hội', bin: '999888', assetPath: 'assets/banks/vbsp.png'),
    BankInfo(code: 'MVAS', shortName: 'MVAS', name: 'Trung tâm Dịch vụ số Mobifone – Chi nhánh Tổng Công ty viễn thông Mobifone', bin: '971032', assetPath: 'assets/banks/mvas.png'),
    BankInfo(code: 'ICBC', shortName: 'ICBC', name: 'Ngân hàng Công thương Trung Quốc – Chi nhánh thành phố Hà Nội', bin: '963669', assetPath: 'assets/banks/icbc.png'),
    BankInfo(code: 'ESUN', shortName: 'ESUN', name: 'Ngân hàng Thương mại TNHH E.SUN – Chi nhánh Đồng Nai (ESUNBANK)', bin: '963686', assetPath: 'assets/banks/esun.png'),
    BankInfo(code: 'BSP', shortName: 'BSP', name: 'Ngân hàng SinoPac - Chi nhánh Thành phố Hồ Chí Minh', bin: '970465', assetPath: 'assets/banks/bsp.png'),
    BankInfo(code: 'BOCHK', shortName: 'BOCHK', name: 'Ngân hàng Bank of China (Hong Kong) Limited – Chi nhánh Hồ Chí Minh', bin: '963688', assetPath: 'assets/banks/bochk.png'),
    BankInfo(code: 'BNP HN', shortName: 'BNP HN', name: 'Ngân hàng BNP Paribas – Chi nhánh Hà Nội', bin: '963668', assetPath: 'assets/banks/bnp hn.png'),
    BankInfo(code: 'BIDC', shortName: 'BIDC', name: 'Ngân hàng Đầu Tư Và Phát Triển Campuchia - Chi nhánh Hà Nội', bin: '555666', assetPath: 'assets/banks/bidc.png'),
    BankInfo(code: 'BNP HCM', shortName: 'BNP HCM', name: 'Ngân hàng BNP Paribas – Chi nhánh Thành phố Hồ Chí Minh', bin: '963666', assetPath: 'assets/banks/bnp hcm.png'),
    BankInfo(code: 'VICASSO', shortName: 'ViCasso', name: 'Ví Casso by Bảo Kim', bin: '971022', assetPath: 'assets/banks/vicasso.png'),
    BankInfo(code: 'IVB', shortName: 'IndovinaBank', name: 'Ngân hàng TNHH Indovina', bin: '970434', assetPath: 'assets/banks/ivb.png'),
    BankInfo(code: 'CBB', shortName: 'CBBank', name: 'Ngân hàng Thương mại trách nhiệm hữu hạn một thành viên Ngoại thương Công nghệ số (Vietcombank Neo Limited)', bin: '970444', assetPath: 'assets/banks/cbb.png'),
    BankInfo(code: 'CIMB', shortName: 'CIMB', name: 'Ngân hàng TNHH MTV CIMB Việt Nam', bin: '422589', assetPath: 'assets/banks/cimb.png'),
    BankInfo(code: 'DBS', shortName: 'DBSBank', name: 'DBS Bank Ltd - Chi nhánh Thành phố Hồ Chí Minh', bin: '796500', assetPath: 'assets/banks/dbs.png'),
    BankInfo(code: 'Vikki', shortName: 'Vikki', name: 'Ngân hàng TNHH Một thành viên số Vikki', bin: '970406', assetPath: 'assets/banks/vikki.png'),
    BankInfo(code: 'GPB', shortName: 'GPBank', name: 'Ngân hàng Thương mại TNHH MTV Dầu Khí Toàn Cầu', bin: '970408', assetPath: 'assets/banks/gpb.png'),
    BankInfo(code: 'HLBVN', shortName: 'HongLeong', name: 'Ngân hàng TNHH MTV Hong Leong Việt Nam', bin: '970442', assetPath: 'assets/banks/hlbvn.png'),
    BankInfo(code: 'HSBC', shortName: 'HSBC', name: 'Ngân hàng TNHH MTV HSBC (Việt Nam)', bin: '458761', assetPath: 'assets/banks/hsbc.png'),
    BankInfo(code: 'IBK - HN', shortName: 'IBKHN', name: 'Ngân hàng Công nghiệp Hàn Quốc - Chi nhánh Hà Nội', bin: '970455', assetPath: 'assets/banks/ibk - hn.png'),
    BankInfo(code: 'IBK - HCM', shortName: 'IBKHCM', name: 'Ngân hàng Công nghiệp Hàn Quốc - Chi nhánh TP. Hồ Chí Minh', bin: '970456', assetPath: 'assets/banks/ibk - hcm.png'),
    BankInfo(code: 'CITIBANK', shortName: 'Citibank', name: 'Ngân hàng Citibank, N.A. - Chi nhánh Hà Nội', bin: '533948', assetPath: 'assets/banks/citibank.png'),
    BankInfo(code: 'NHB HN', shortName: 'Nonghyup', name: 'Ngân hàng Nonghyup - Chi nhánh Hà Nội', bin: '801011', assetPath: 'assets/banks/nhb hn.png'),
    BankInfo(code: 'PBVN', shortName: 'PublicBank', name: 'Ngân hàng TNHH MTV Public Việt Nam', bin: '970439', assetPath: 'assets/banks/pbvn.png'),
    BankInfo(code: 'SCVN', shortName: 'StandardChartered', name: 'Ngân hàng TNHH MTV Standard Chartered Bank Việt Nam', bin: '970410', assetPath: 'assets/banks/scvn.png'),
    BankInfo(code: 'UOB', shortName: 'UnitedOverseas', name: 'Ngân hàng United Overseas - Chi nhánh TP. Hồ Chí Minh', bin: '970458', assetPath: 'assets/banks/uob.png'),
    BankInfo(code: 'VRB', shortName: 'VRB', name: 'Ngân hàng Liên doanh Việt - Nga', bin: '970421', assetPath: 'assets/banks/vrb.png'),
    BankInfo(code: 'WVN', shortName: 'Woori', name: 'Ngân hàng TNHH MTV Woori Việt Nam', bin: '970457', assetPath: 'assets/banks/wvn.png'),
    BankInfo(code: 'KBHN', shortName: 'KookminHN', name: 'Ngân hàng Kookmin - Chi nhánh Hà Nội', bin: '970462', assetPath: 'assets/banks/kbhn.png'),
    BankInfo(code: 'KBHCM', shortName: 'KookminHCM', name: 'Ngân hàng Kookmin - Chi nhánh Thành phố Hồ Chí Minh', bin: '970463', assetPath: 'assets/banks/kbhcm.png'),
  ];

  static String? logoFor(String walletName) {
    final q = walletName.trim().toLowerCase().replaceAll(' ', '');
    if (q.isEmpty) return null;
    for (final b in banks) {
      final s = b.shortName.toLowerCase().replaceAll(' ', '');
      final c = b.code.toLowerCase();
      if (q == s || q == c) return b.assetPath;
    }
    return null;
  }
}
