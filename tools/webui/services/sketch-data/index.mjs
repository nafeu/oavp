import _ from "lodash";

import {
  ANIMATION_SPEED_MULTIPLIER,
  BROLL_CAMERA_PRESETS,
  INVALID_TAGS,
} from "../../constants.mjs";

import { getConceptMaps } from "../concept-maps/index.mjs";

// A "sketch data object" is oavp's saved sketch (exports/<id>.json): the scene as data, plus the metadata the
// viewer and packaging use. This module builds it from what the sketch sends (an export snapshot).

export const PRINT_OFFSETS = {
  "print-offset-1x1": 1680,
  "print-offset-2x3": 2400,
  "print-offset-3x4": 2220,
  "print-offset-4x5": 2112,
  "print-offset-11x14": 2143,
  "print-offset-international": 2308
};

export const getValidTags = () => {
  let output = [];

  const conceptMaps = getConceptMaps();

  _.each(conceptMaps, conceptMap => {
    conceptMap.split('\n').forEach(line => {
      if (line.includes('|')) {
        output.push(line);
      }
    });
  });

  output = _.chain(output.map(line => line.split('|')[0].split('_')))
    .flatten()
    .map(line => _.lowerCase(line))
    .uniq()
    .difference(INVALID_TAGS)
    .value()

  return output;
}

export const getHexAlphaColorByInt = integerColor => {
  const alpha = (integerColor >> 24) & 0xFF;
  const red = (integerColor >> 16) & 0xFF;
  const green = (integerColor >> 8) & 0xFF;
  const blue = integerColor & 0xFF;

  const alphaHex = alpha.toString(16).padStart(2, '0');
  const redHex = red.toString(16).padStart(2, '0');
  const greenHex = green.toString(16).padStart(2, '0');
  const blueHex = blue.toString(16).padStart(2, '0');

  const hexColor = `#${redHex}${greenHex}${blueHex}${alphaHex}`;

  return hexColor;
}

export const getHexColorByInt = integerColor => {
  return getHexAlphaColorByInt(integerColor).substring(0, 7).toUpperCase();
}

export const getBrollAnimationOverrides = nameWithTags => {
  const output = BROLL_CAMERA_PRESETS.map(({
    cameraPresetName,
    modValue,
    orientation,
    easing
  }) => {
    if (nameWithTags === 'camera') {
      return {
        cameraPresetName,
        orientation,
        easing,
        zModValue: modValue
      }
    }

    const animations = nameWithTags.split('_').filter(item => item.includes('camera^'));

    if (animations.length === 0) {
      return null;
    }

    const multiplier = ANIMATION_SPEED_MULTIPLIER[animations[0].split('^')[1]];

    return {
      cameraPresetName,
      easing,
      orientation,
      zModValue: modValue * multiplier
    }
  });

  return _.compact(output).length === 0 ? [] : output;
}


export const COLOR_KEYS = ["background", "accentA", "accentB", "accentC", "accentD"];

/**
 * Builds a sketch data object from an export snapshot (what the sketch sends for `export`):
 *   snapshot  { date, palette, seed, colors: { background, accentA.. : int }, objects: [{ name, shape, properties }] }
 *   generatorObject  the objects the generator last sent to the sketch (kept so a saved sketch can be reseeded)
 */
export const buildSketchDataObjectFromSnapshot = ({ snapshot, generatorObject }) => {
  const validTags = getValidTags();

  const objects = snapshot.objects.map(({ name, shape, properties }) => ({
    name,
    shape,
    properties: properties.map(({ property, value }) => ({ property, value })),
    animations: getBrollAnimationOverrides(name),
  }));

  const colors = COLOR_KEYS.reduce((mapping, key) => {
    const int = snapshot.colors[key];

    return { ...mapping, [key]: { int, value: getHexColorByInt(int) } };
  }, {});

  const tags = _.sortBy(_.uniq(
    objects.flatMap(({ name }) => name.split("_")).filter(tag => _.includes(validTags, tag))
  ));

  return {
    date: snapshot.date,
    palette: snapshot.palette,
    seed: snapshot.seed,
    ...(generatorObject ? { generatorObject } : {}),
    objects,
    tags,
    colors,
    ...PRINT_OFFSETS,
  };
};
