/// Tautan `domark://billing/...` dari halaman kembali PayPal.
library;

import 'package:app_links/app_links.dart';

Stream<Uri> incomingLinks() => AppLinks().uriLinkStream;
