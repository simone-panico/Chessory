#pragma once

#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct SFEngine SFEngine;
typedef void (*SFInfoCallback)(void *context, int depth, int rank, bool isMate, int value, const char *pv);
typedef void (*SFFinishedCallback)(void *context);

SFEngine *sf_create(const char *networkDirectory, void *context, SFInfoCallback onInfo, SFFinishedCallback onFinished);
void sf_set_option(SFEngine *engine, const char *name, const char *value);
bool sf_set_position(SFEngine *engine, const char *fen);
void sf_go_depth(SFEngine *engine, int depth);
void sf_stop(SFEngine *engine);
void sf_destroy(SFEngine *engine);

#ifdef __cplusplus
}
#endif
