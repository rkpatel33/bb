import { useEffect, useEffectEvent, useState } from "react";
import { AppState, StyleSheet } from "react-native";
import Animated, { FadeOut } from "react-native-reanimated";
import { composerTray } from "../../../modules/composer-tray";
import { revealApp } from "@/app-shell";

const MAX_VISIBLE_MS = 8000;

export function usePagePictureSaver(
  key: string | null,
  onSave: () => void,
): void {
  const saved = useEffectEvent(onSave);
  useEffect(() => {
    if (key === null || composerTray?.isEnabled !== true) return;
    const subscription = AppState.addEventListener("change", (state) => {
      if (state !== "inactive") return;
      void composerTray?.savePagePicture(key);
      saved();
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
  const [isExpired, setIsExpired] = useState(false);
  useEffect(() => {
    const timer = setTimeout(() => setIsExpired(true), MAX_VISIBLE_MS);
    return () => clearTimeout(timer);
  }, []);
  if (uri === null || isPagePainted || isExpired) return null;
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
      style={[StyleSheet.absoluteFill, { pointerEvents: "none" }]}
    />
  );
}
