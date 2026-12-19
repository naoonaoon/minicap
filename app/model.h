#include <stdbool.h>
// Main thread only. Copy borrowed slices before mutating history, queue or merge results.
typedef struct { const void *bytes; long size; } Slice;
typedef struct { Slice value, source; long rank; int kind; bool pinned; } View;
enum { TextClip, URLClip, ImageClip };
void mc_record(const void *, long, const char *, int);
long mc_search(const char *, int);
long mc_count(void);
bool mc_get(long, View *);
void mc_toggle(long);
long mc_selected(void);
void mc_reset(void);
void mc_start(void);
long mc_next(View *);
bool mc_advance(bool cancel); // True when queue images were released.
void mc_images(void *target, void (*add)(void *, const Slice *));
bool mc_merge(const char *, Slice *);
bool mc_load(const char *);
// Transfer the deep copy to the serial writer. mc_save consumes it even on failure.
typedef struct Snapshot Snapshot;
Snapshot *mc_snapshot(void);
void mc_omit_image(Snapshot *, const char *);
bool mc_save(Snapshot *, const char *);
void mc_limit(long);
void mc_clear(void);
void mc_edit(long, bool);
