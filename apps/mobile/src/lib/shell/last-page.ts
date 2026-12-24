const RESTORE_WINDOW_MS = 8 * 60 * 60 * 1000;

export interface LastPageStorage {
  getString(key: string): string | undefined;
  set(key: string, value: string): void;
}

export function rememberLastPage(
  storage: LastPageStorage,
  profileId: string,
  path: string,
  now: number,
): void {
  storage.set(`shell.last-page.${profileId}`, `${now} ${path}`);
}

export function readLastPage(
  storage: LastPageStorage,
  profileId: string,
  now: number,
): string | null {
  const match = /^(\d+) (\/.*)$/u.exec(
    storage.getString(`shell.last-page.${profileId}`) ?? "",
  );
  if (match?.[1] === undefined || match[2] === undefined) return null;
  const age = now - Number(match[1]);
  return age >= 0 && age < RESTORE_WINDOW_MS ? match[2] : null;
}
