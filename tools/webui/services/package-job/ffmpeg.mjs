// Argument lists for the ffmpeg runs that turn a render into a package. They are passed to spawn() as arrays, so
// nothing is ever interpreted by a shell. Pure functions: the caller decides where files live.

// Print sizes: [name, crop width, offset key in the sketch data object]. Every crop is 4320 tall.
export const PRINT_SIZES = [
  { name: "1x1", width: 4320, offsetKey: "print-offset-1x1" },
  { name: "2x3", width: 2880, offsetKey: "print-offset-2x3" },
  { name: "3x4", width: 3240, offsetKey: "print-offset-3x4" },
  { name: "4x5", width: 3456, offsetKey: "print-offset-4x5" },
  { name: "11x14", width: 3394, offsetKey: "print-offset-11x14" },
  { name: "international", width: 3063, offsetKey: "print-offset-international" },
];

const BASE = ["-hide_banner", "-loglevel", "error", "-y"];

// Plays the recording `speed` times faster (the old `setpts=0.1*PTS`, still 30 fps out).
export const speedUpArgs = ({ input, output, speed = 10 }) => [
  ...BASE, "-i", input, "-vf", `setpts=${1 / speed}*PTS`, "-an", output,
];

// A 9:16 version: the video centered over a blurred-by-scaling, cropped copy of itself.
export const verticalArgs = ({ input, output }) => [
  ...BASE, "-i", input, "-vf",
  "split[original][copy];[copy]scale=-1:ih*(16/9)*(16/9),crop=w=ih*9/16[copy_cropped];"
  + "[copy_cropped][original]overlay=(main_w-overlay_w)/2:(main_h-overlay_h)/2",
  output,
];

// Joins videos (paths without quotes or newlines) into one without re-encoding them.
export const concatListText = (files) => {
  files.forEach((file) => {
    if (/['\n\r]/.test(file)) {
      throw new Error(`Can't list ${file} for ffmpeg.`);
    }
  });

  return `${files.map((file) => `file '${file}'`).join("\n")}\n`;
};

export const concatArgs = ({ list, output }) => [...BASE, "-f", "concat", "-safe", "0", "-i", list, "-c", "copy", output];

export const cropArgs = ({ input, output, width, offset }) => [
  ...BASE, "-i", input, "-vf", `crop=${width}:4320:${Number(offset)}:0`, output,
];

// A label travels through three parsers: drawtext (% starts an expansion), the filter's option list (\ ' :) and the
// filtergraph (\ ' [ ] , ;). Each level gets its escapes, so the label stays plain text whatever it contains.
export const escapeDrawtext = (text) => String(text)
  .replace(/[\r\n]/g, " ")
  .replace(/%/g, "\\%")
  .replace(/[\\':]/g, (character) => `\\${character}`)
  .replace(/[\\'[\],;]/g, (character) => `\\${character}`);

export const watermarkArgs = ({ input, output, label, fontFile }) => [
  ...BASE, "-i", input, "-vf",
  `drawtext=text=${escapeDrawtext(`nafeuvisual.space : ${label}`)}:fontfile=${escapeDrawtext(fontFile)}:fontsize=48:`
  + "fontcolor=white:box=1:boxcolor=black@0.75:boxborderw=16:x=(w-text_w-50):y=(h-text_h-50)",
  "-codec:a", "copy", output,
];

// The Vulkan upscaler, run twice for 4x.
export const upscaleArgs = ({ input, output }) => ["-i", input, "-o", output, "-s", "2", "-n", "2"];
