# Project environment for motog7play-mainline.
#
# Load it from the project root with:
#   . ./env.sh
#
# Scripts may set PROJECT_DIR before loading this file, so they also
# work when called from another directory. Existing KERNEL_DIR/K
# values are respected instead of being overwritten.

PROJECT_DIR=${PROJECT_DIR:-$(pwd)}
KERNEL_DIR=${KERNEL_DIR:-"$PROJECT_DIR/linux"}
K=${K:-"$KERNEL_DIR"}

export PROJECT_DIR KERNEL_DIR K

echo "PROJECT_DIR=$PROJECT_DIR"
echo "KERNEL_DIR=$KERNEL_DIR"

