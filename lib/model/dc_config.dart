// To parse this JSON data, do
//
//     final dcConfig = dcConfigFromJson(jsonString);

class DcConfig {
  final String host;
  final String securityKey;

  DcConfig({required this.host, required this.securityKey});
}
