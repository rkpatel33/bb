import { useEffect, useState } from "react";
import { AppState, StyleSheet } from "react-native";
import Animated, { FadeOut } from "react-native-reanimated";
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

interface LaunchPictureProps {
  pictureKey: string;
  isPagePainted: boolean;
}

export function LaunchPicture({
  pictureKey,
  isPagePainted,
}: LaunchPictureProps) {
  const [uri] = useState(() =>
    composerTray?.isEnabled === true
      ? composerTray.pagePicture(pictureKey)
      : null,
  );
  if (uri === null || isPagePainted) return null;
  return (
    <Animated.Image
      exiting={FadeOut.duration(120)}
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
