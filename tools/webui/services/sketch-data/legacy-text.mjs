import _ from "lodash";

import {
  COLOR_EXTRACTION_REGEX,
  OAVP_OBJECT_PROPERTIES,
  OBJECT_NAME_AND_SHAPE_REGEX,
  OBJECT_PROPERTY_KEY_AND_VALUE_REGEX,
} from "../../constants.mjs";

import { getValidTags, getBrollAnimationOverrides, getHexColorByInt, PRINT_OFFSETS } from "./index.mjs";

// Reads the old export format (the Processing source the sketch used to write to export.txt, with a //GENOBJ: line)
// into a sketch data object. Only for converting exports saved before the json format (see scripts/migrate-exports.mjs).

export const buildSketchDataObject = sketchFileContent => {
  const output = {}

  const allSketchFileLines = sketchFileContent
    .split('\n')
    .filter(line => line !== '')

  allSketchFileLines.forEach(line => {
    const isMetaData = _.includes(line, '//');
    const isObjectDeclaration = _.includes(line, 'objects.add');
    const isEditorColorAction = _.includes(
      [
        'editor.setBackgroundColor',
        'editor.setAccentA',
        'editor.setAccentB',
        'editor.setAccentC',
        'editor.setAccentD'
      ],
      line.split('(')[0],
    );

    if (isMetaData) {
      const regex = /\/\/([^:]+):(.*)/;

      const match = line.match(regex);

      if (match) {
        const [, key, value] = match;

        const formattedKey = _.lowerCase(key);

        if (formattedKey === 'genobj') {
          output.generatorObject = JSON.parse(value);
        } else {
          output[formattedKey] = formattedKey === 'seed' ? Number(value) : value
        }
      }
    }

    if (isObjectDeclaration) {
      const [nameAndShape, ...allProperties] = line.split('.set')

      const [, objectName, objectShape] = nameAndShape.match(OBJECT_NAME_AND_SHAPE_REGEX);

      const properties = allProperties.map(keyValuePair => {
        const [, propertyKey, propertyValue] = keyValuePair.match(OBJECT_PROPERTY_KEY_AND_VALUE_REGEX);

        const isString = _.find(OAVP_OBJECT_PROPERTIES, { property: propertyKey }).type === "String";

        return {
          property: propertyKey,
          value: isString ? propertyValue : Number(propertyValue)
        }
      });

      output.objects = [
        ...(output.objects || []),
        {
          name: objectName,
          shape: objectShape,
          properties,
          animations: getBrollAnimationOverrides(objectName)
        }
      ]

      const allTags = objectName.split('_');

      output.tags = _.sortBy(_.uniq([
        ...(output.tags || []),
        ...allTags.filter(tag => _.includes(getValidTags(), tag))
      ]))
    }

    if (isEditorColorAction) {
      let colorObjectKey;

      if (line.includes('AccentA')) { colorObjectKey = 'accentA' }
      else if (line.includes('AccentB')) { colorObjectKey = 'accentB' }
      else if (line.includes('AccentC')) { colorObjectKey = 'accentC' }
      else if (line.includes('AccentD')) { colorObjectKey = 'accentD' }
      else { colorObjectKey = 'background' }

      const colorInt = Number(line.match(COLOR_EXTRACTION_REGEX)[1]);
      const colorHex = getHexColorByInt(colorInt);
      const colorObjectValue = { int: colorInt, value: colorHex }

      output.colors = { ...output.colors, [colorObjectKey]: colorObjectValue }
    }

    Object.assign(output, PRINT_OFFSETS);
  });

  return output
}
