import { randomScrambleForEvent } from "cubing/scramble";
import { setSearchDebug } from "cubing/search";

setSearchDebug({ scramblePrefetchLevel: "none" });

export const generarMezcla = async (evento) => (
    (await randomScrambleForEvent(evento)).toString().replace(/\s+/g, " ").trim()
);
