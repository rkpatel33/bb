const RESTORE_WINDOW_MS = 8 * 60 * 60 * 1000;

export interface LastPageStorage {
  getString(key: string): string | undefined;
  set(key: string, value: string): void;
  remove(key: string): void;
}

function storageKey(profileId: string): string {
  return `shell.last-page.${profileId}`;
}

export function rememberLastPage(
  storage: LastPageStorage,
  profileId: string,
  path: string,
  now: number,
): void {
  const [pathname] = path.split(/[?#]/u);
  storage.set(storageKey(profileId), `${now} ${pathname}`);
}

export function forgetLastPage(
  storage: LastPageStorage,
  profileId: string,
): void {
  storage.remove(storageKey(profileId));
}

export function readLastPage(
  storage: LastPageStorage,
  profileId: string,
  now: number,
): string | null {
  const match = /^(\d+) (\/.*)$/u.exec(
    storage.getString(storageKey(profileId)) ?? "",
  );
  if (match?.[1] === undefined || match[2] === undefined) return null;
  const age = now - Number(match[1]);
  if (age >= 0 && age < RESTORE_WINDOW_MS) return match[2];
  forgetLastPage(storage, profileId);
  return null;
}
