import _ from "lodash";
import fs from "fs";
import { weaveTopics } from "topic-weaver";

import {
  COLOR_EXTRACTION_REGEX,
  SANDBOX_CONCEPT_MAPS_FILE_NAME,
  SINGLE_LINE_PARAMETER_SET_DELIMITER,
  INVALID_TAGS,
  OAVP_OBJECT_PROPERTIES,
  ENTITY_NAME_REGEX,
  OBJECT_NAME_AND_SHAPE_REGEX,
  OBJECT_NAME_REGEX,
  OBJECT_PROPERTIES_REGEX,
  OBJECT_PROPERTY_KEY_AND_VALUE_REGEX,
  ANIMATION_SPEED_MULTIPLIER,
  BROLL_CAMERA_PRESETS,
  DUMP_FILE_PATH
} from '../../constants.mjs';

import { getConceptMaps } from '../concept-maps/index.mjs';
import { getValidTags, getBrollAnimationOverrides, getHexColorByInt, PRINT_OFFSETS } from '../sketch-data/index.mjs';

export { getValidTags, getBrollAnimationOverrides };

import {
  wsServerBroadcast,
  compareFiles,
  splitString,
  getOverridesFromParameterSet,
  clearCache,
} from '../../helpers.mjs';

let presetOutput = "";
let processedDiff = [];

export const handlePresetEvent = ({ wsClients }) => {
  presetOutput = "";
  processedDiff = [];
  const allPresetOutputs = []; // Collect all preset outputs

  compareFiles().forEach((line) => {
    processedDiff = [...processedDiff, ...splitString(line)];
  });

  processedDiff.forEach((line) => {
    // Skip lines that don't include .add(
    if (!line.includes(".add(")) {
      return;
    }

    // Check entity name first to skip "camera" or "background"
    const entityMatch = line.match(ENTITY_NAME_REGEX);
    if (entityMatch && entityMatch[1]) {
      const entityName = entityMatch[1];

      // Skip processing for "camera" or "background" entities
      if (entityName === "camera" || entityName === "background") {
        return;
      }
    }

    const match = line.match(OBJECT_NAME_REGEX);
    if (match && match[1]) {
      const objectName = match[1];
      presetOutput = `${objectName}|`;

      // Also process .set() calls on the same line (for exportAllObjectData format)
      const regex = OBJECT_PROPERTIES_REGEX;
      let propertyMatch;
      while ((propertyMatch = regex.exec(line)) !== null) {
        const property = propertyMatch[1].trim();
        const value = propertyMatch[2].trim().replace(/["']/g, "");

        // Find the property definition to get its default value
        const propertyDef = OAVP_OBJECT_PROPERTIES.find(p => p.property === property);

        // Only include property if value differs from default
        if (propertyDef) {
          const defaultValue = propertyDef.defaultValue;
          let shouldInclude = false;

          // Compare based on type
          if (propertyDef.type === "String") {
            shouldInclude = value !== String(defaultValue);
          } else if (propertyDef.type === "int") {
            shouldInclude = Number(value) !== Number(defaultValue);
          } else if (propertyDef.type === "float") {
            shouldInclude = parseFloat(value) !== parseFloat(defaultValue);
          } else if (propertyDef.type === "color") {
            shouldInclude = Number(value) !== Number(defaultValue);
          } else {
            // Fallback: include if values don't match as strings
            shouldInclude = value !== String(defaultValue);
          }

          if (shouldInclude) {
            presetOutput += `${property}:${value};`;
          }
        } else {
          // If property not found in definitions, include it (might be custom)
          presetOutput += `${property}:${value};`;
        }
      }

      // If we have a complete preset output, collect it (for exportAllObjectData format)
      if (presetOutput.includes('|') && presetOutput.length > 1) {
        console.log(`[ oavp-webui:preset-event ] Added preset: ${presetOutput}`);
        wsServerBroadcast({
          message: JSON.stringify({
            command: "preset-builder-result",
            data: presetOutput,
          }),
          wsClients,
        });
        allPresetOutputs.push(presetOutput);
        presetOutput = ""; // Reset for next object
      }
    }
  });

  // Write any remaining preset output (for exportObjectData format where .set() calls are on separate lines)
  if (presetOutput && presetOutput.length > 0) {
    console.log(`[ oavp-webui:preset-event ] Added preset: ${presetOutput}`);
    wsServerBroadcast({
      message: JSON.stringify({
        command: "preset-builder-result",
        data: presetOutput,
      }),
      wsClients,
    });
    allPresetOutputs.push(presetOutput);
  }

  // Write all collected preset outputs to file, replacing all content
  if (allPresetOutputs.length > 0) {
    // Use literal string {prefab_name} as a macro placeholder
    const prefabName = '{prefab_name}';

    // Format each preset with prefab name suffix and variant letter
    const formattedPresets = allPresetOutputs.map((preset, index) => {
      const variantLetter = String.fromCharCode(97 + index); // a, b, c, etc.
      const variantName = `${prefabName}_${variantLetter}`;

      // Extract object name and properties from preset (format: "ObjectName|prop:val;prop:val;")
      const [objectName, properties] = preset.split('|');
      const formattedObjectName = `${objectName}_${prefabName}`;

      return {
        variantName,
        objectName: formattedObjectName,
        properties: properties || ''
      };
    });

    // Build the formatted output
    const variantList = formattedPresets.map(p => `[${p.variantName}]`).join('&');
    const header = `#${prefabName}\n${variantList}\n\n`;

    const sections = formattedPresets.map(preset => {
      return `#${preset.variantName}\n${preset.objectName}|${preset.properties}\n`;
    }).join('\n');

    const fileContent = header + sections;
    fs.writeFileSync(DUMP_FILE_PATH, fileContent, 'utf-8');
  } else {
    // If no outputs, clear the file
    fs.writeFileSync(DUMP_FILE_PATH, '', 'utf-8');
  }
};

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

export const handleSandboxConceptMapsFileEvent = wsClients => {
  const conceptMap = fs.readFileSync(SANDBOX_CONCEPT_MAPS_FILE_NAME, 'utf8');

  const { topics: encodedParameters, issues } = weaveTopics(conceptMap, 1, {
    generatorOptions: { strictMode: true },
  });

  if (issues.length > 0) {
    console.log(`[ oavp-webui:filewatch-event-handlers ] Issues in sandbox concept map:`)
    console.log(JSON.stringify(issues, null, 2));
  }

  const objects = [];

  const singleLineParameterSets = encodedParameters[0].split(
    SINGLE_LINE_PARAMETER_SET_DELIMITER,
  );

  singleLineParameterSets.forEach((singleLineParameterSet, index) => {
    const { overrides, objectName, objectTags } =
      getOverridesFromParameterSet(singleLineParameterSet);

    objects.push({
      oavpObject: objectName,
      params: overrides,
      id: `${objectName}_sandbox_${objectTags.length > 0 ? `_${objectTags.join("_")}` : ""
        }_${index}`,
    });
  });

  console.log(`[ oavp-webui:sandbox-event ] Emitting sandbox update...`);
  wsServerBroadcast({
    message: JSON.stringify({
      command: "sandbox",
      objects
    }),
    wsClients: [wsClients]
  });

  clearCache();
};
