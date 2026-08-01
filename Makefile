# ---------------------------------------------------------------------------
# GLOMAP-mode standalone aerosol box model
#
#   make            build bin/glomap_box
#   make run        build and run the boundary-layer case
#   make test       build and run the regression tests
#   make check      report any external (unstubbed) module dependencies
#   make clean      remove build products
#
# Dependency ordering is generated from the sources by
# tools/gen_build_order.py, so adding a file needs no Makefile edit.
# ---------------------------------------------------------------------------

# `FC ?=` will not work here: make defines FC=f77 as a built-in default, so
# the variable is already set. Only override when the value came from make.
ifeq ($(origin FC),default)
  FC := gfortran
endif

BUILD   ?= build
BIN     ?= bin
SRC     ?= src
UKCA_ROOT ?= ../ukca
TARGET  := $(BIN)/glomap_box

# -fno-range-check is required: the vendored UKCA sources use integer
# constants (missing-data indicators) that overflow the default checks.
FCFLAGS ?= -O2 -ffree-line-length-none -fno-range-check -J$(BUILD) -I$(BUILD)

# Deliberately `:=` not `?=`: the box model needs no link flags, and `?=`
# would inherit a stray LDFLAGS from the user's shell profile. A command-line
# override (make LDFLAGS=...) still takes precedence over this.
LDFLAGS :=

# Stricter build used by `make debug`.
DEBUGFLAGS := -O0 -g -ffree-line-length-none -fno-range-check \
              -fcheck=bounds,pointer -ffpe-trap=invalid,zero,overflow \
              -finit-real=snan -J$(BUILD) -I$(BUILD)

COMPILE = $(FC) $(FCFLAGS) -c $< -o $@

DEPFILE := $(BUILD)/depend.mk

.PHONY: all run test check clean debug distclean verify-vendor

all: $(TARGET)

$(BUILD) $(BIN):
	@mkdir -p $@

# Regenerate dependencies whenever any source file changes.
$(DEPFILE): $(shell find $(SRC) -name '*.F90') | $(BUILD)
	@python3 tools/gen_build_order.py --make $(BUILD) $(SRC) > $@

-include $(DEPFILE)

$(TARGET): $(OBJS) | $(BIN)
	$(FC) $(FCFLAGS) $(OBJS) -o $@ $(LDFLAGS)
	@echo "built $@"

debug:
	@$(MAKE) FCFLAGS="$(DEBUGFLAGS)" all

run: $(TARGET)
	@mkdir -p out
	./$(TARGET) namelists/boundary_layer.nml

test: $(TARGET)
	@./tests/run_tests.sh

check:
	@python3 tools/gen_build_order.py --check $(SRC)

# Confirm src/ukca/ is upstream UKCA plus exactly patches/, nothing more.
verify-vendor:
	@UKCA_ROOT=$(UKCA_ROOT) ./tools/verify_vendor.sh

clean:
	rm -rf $(BUILD) $(BIN)

distclean: clean
	rm -rf out
