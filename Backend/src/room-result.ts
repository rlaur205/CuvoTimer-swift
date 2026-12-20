export interface EditableRoomResult {
  baseMilliseconds: number;
  originalInspectionPlusTwo: boolean;
  penalty: "ok" | "plus_two" | "dnf";
  revision: number;
}

export function parseEditableResult(input: unknown): EditableRoomResult | undefined {
  if (!input || typeof input !== "object" || Array.isArray(input)) return;
  const value = input as Partial<EditableRoomResult>;
  const { baseMilliseconds, originalInspectionPlusTwo, penalty, revision } = value;
  if (typeof baseMilliseconds !== "number" || !Number.isSafeInteger(baseMilliseconds) ||
      baseMilliseconds < 10 || baseMilliseconds > Number.MAX_SAFE_INTEGER - 2000 ||
      typeof originalInspectionPlusTwo !== "boolean" ||
      (penalty !== "ok" && penalty !== "plus_two" && penalty !== "dnf") ||
      typeof revision !== "number" || !Number.isSafeInteger(revision) || revision < 0 ||
      (revision === 0 && penalty !== "ok")) return;
  return { baseMilliseconds, originalInspectionPlusTwo, penalty, revision };
}

export function roomMark(result: EditableRoomResult) {
  const plusTwo = result.penalty !== "dnf" && (result.originalInspectionPlusTwo || result.penalty === "plus_two");
  return {
    milliseconds: result.penalty === "dnf" ? null : result.baseMilliseconds + (plusTwo ? 2000 : 0),
    inspectionPlusTwo: plusTwo ? true : undefined,
  } as const;
}
