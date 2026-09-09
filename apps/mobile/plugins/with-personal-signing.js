const { withEntitlementsPlist } = require("expo/config-plugins");

// Personal builds sign with a free/basic Apple Development profile that carries
// neither Push Notifications nor Associated Domains. Xcode fails the build
// outright when the entitlements ask for capabilities the profile lacks, so
// strip them at prebuild time. `ios/` is gitignored and regenerated, which is
// why this belongs in a plugin rather than a hand edit to the generated file.
module.exports = function withPersonalSigning(config) {
  return withEntitlementsPlist(config, (modConfig) => {
    delete modConfig.modResults["aps-environment"];
    delete modConfig.modResults["com.apple.developer.associated-domains"];
    return modConfig;
  });
};
