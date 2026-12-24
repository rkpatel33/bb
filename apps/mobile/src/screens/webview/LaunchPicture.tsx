import { useEffect, useState } from "react";
import { AppState, Image, StyleSheet } from "react-native";
import { composerTray } from "../../../modules/composer-tray";
import { revealApp } from "@/app-shell";

export function usePagePictureSaver(key: string | null): void {
  useEffect(() => {
    if (key === null || composerTray?.isEnabled !== true) return;
    const subscription = AppState.addEventListener("change", (state) => {
      if (state === "inactive") void composerTray?.savePagePicture(key);
    });
    return () => subscription.remove();
  }, [key]);
}

export function LaunchPicture({ pictureKey }: { pictureKey: string }) {
  const [uri] = useState(() =>
    composerTray?.isEnabled === true
      ? composerTray.pagePicture(pictureKey)
      : null,
  );
  if (uri === null) return null;
  return (
    <Image
      testID="launch-picture"
      source={{ uri }}
      fadeDuration={0}
      onLoadEnd={() => {
        revealApp();
        composerTray?.markLaunch("picture");
      }}
      resizeMode="cover"
      style={StyleSheet.absoluteFill}
    />
  );
}
