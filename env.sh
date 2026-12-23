# Project environment for motog7play-mainline.
#
# Load it from the project root with:
#   . ./env.sh
#
# After loading:
#   PROJECT_DIR = current project directory
#   KERNEL_DIR  = $PROJECT_DIR/linux
#   K           = same as KERNEL_DIR (used by compile.sh)

PROJECT_DIR=${PROJECT_DIR:-$(pwd)}
KERNEL_DIR=${KERNEL_DIR:-"$PROJECT_DIR/linux"}
K=${K:-"$KERNEL_DIR"}


export PROJECT_DIR KERNEL_DIR K

echo "PROJECT_DIR=$PROJECT_DIR"
echo "KERNEL_DIR=$KERNEL_DIR"
