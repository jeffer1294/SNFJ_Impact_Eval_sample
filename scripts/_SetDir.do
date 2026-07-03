* Directory setting - SNFJ Impact Evaluation replication
*
* This is the source of truth for directory paths. Every other do-file in this project pulls its paths from the globals defined here.
*
* HOW TO USE:
* 1. Edit the line below ("global root ...") so it matches your machine.
* 2. Make sure the four sub-folders below (scripts, data, logs, Figures) exist inside your root. Create them if they don't.
* 3. After that, you can run any script in the scripts/ folder directly: each subscript automatically runs this _SetDir.do if globals are missing.

* ---- Change the following to your root directory ----
global root  "your root"

* ---- Sub-folders (do not edit unless you renamed any folder) ----
global CodeDir  "$root/scripts"
global DataDir  "$root/data"
global LogDir   "$root/logs"
global FigDir   "$root/figures"

* Make sure the working directory is the scripts folder so relative references (like `do _SetDir.do`) resolve correctly.
cd "$CodeDir"
