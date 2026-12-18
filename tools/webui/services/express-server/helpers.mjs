import { exec } from "child_process";

export const runCommand = command => {
  return new Promise((resolve, reject) => {
    exec(command, (error, stdout, stderr) => {
      if (error) {
        console.error(`[ oavp:run-command ] error: ${error.message}`);
        reject('error');
        return;
      }
      if (stderr) {
        console.error(`[ oavp:run-command ] stderr: ${stderr}`);
        reject('error');
        return;
      }
      console.log(`[ oavp:run-command ] stdout: ${stdout}`);
      resolve(stdout);
    });
  });
}
