package dev.flutter.plugins.integration_test;

import androidx.annotation.NonNull;
import io.flutter.embedding.engine.plugins.FlutterPlugin;

/**
 * Pengganti kosong untuk referensi plugin pada registrant production hasil generate.
 *
 * Registrant Flutter tetap memuat plugin integration_test yang hanya untuk
 * pengembangan, sedangkan Gradle menghilangkannya dari runtime production.
 * Implementasi kosong ini menjaga referensi tetap valid tanpa membundel
 * pustaka Android test ke APK production.
 */
public final class IntegrationTestPlugin implements FlutterPlugin {
  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {}

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {}
}
