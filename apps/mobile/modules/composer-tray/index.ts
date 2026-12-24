import { requireNativeModule, requireNativeView } from "expo";
import type { ComponentType } from "react";
import { Platform, type ViewProps } from "react-native";

export interface ComposerTrayViewProps extends ViewProps {
  serverUrl: string;
  isOpen: boolean;
  bottomInset: number;
  onMore(): void;
  onFailure(event: { nativeEvent: { message: string } }): void;
}

interface ComposerTrayModule {
  isEnabled: boolean;
  markLaunch(event: "picture" | "ready" | "painted"): void;
  pagePicture(key: string): string | null;
  savePagePicture(key: string): Promise<void>;
  clearPagePictures(): void;
  attachFiles(
    files: readonly { path: string; name: string | null }[],
    serverUrl: string,
  ): Promise<void>;
}

export const composerTray =
  Platform.OS === "ios"
    ? requireNativeModule<ComposerTrayModule>("ComposerTray")
    : null;

export const ComposerTrayView: ComponentType<ComposerTrayViewProps> | null =
  Platform.OS === "ios" ? requireNativeView("ComposerTray") : null;
