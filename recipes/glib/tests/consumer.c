/* Build with pkg-config --cflags --libs gio-2.0 gmodule-2.0 gthread-2.0.
 * Run the same executable linked against the old libraries after upgrading. */
#include <gio/gio.h>
#include <gmodule.h>

static GMutex lock;
static GCond cond;
static gboolean ready;

static gpointer worker (gpointer data)
{
  g_mutex_lock (&lock);
  ready = TRUE;
  g_cond_signal (&cond);
  g_mutex_unlock (&lock);
  return data;
}

int main (void)
{
  GObject *obj = g_object_new (G_TYPE_OBJECT, NULL);
  GFile *file = g_file_new_for_path ("/etc/hosts");
  GThread *thread;
  gint64 deadline;
  GModule *module;
  gpointer symbol = NULL;
  GTimer *timer = g_timer_new ();

  g_assert_true (g_file_query_exists (file, NULL));
  g_assert_true (g_regex_match_simple ("^Sol[a-z]+$", "Solaris", 0, 0));
  module = g_module_open ("libglib-2.0.so.0", G_MODULE_BIND_LAZY);
  g_assert_nonnull (module);
  g_assert_true (g_module_symbol (module, "g_get_monotonic_time", &symbol));
  g_assert_nonnull (symbol);
  g_assert_true (g_module_close (module));

  g_mutex_lock (&lock);
  deadline = g_get_monotonic_time () + 50000;
  while (g_cond_wait_until (&cond, &lock, deadline))
    ;
  g_assert_true (g_get_monotonic_time () >= deadline);
  g_assert_true (g_timer_elapsed (timer, NULL) >= 0.04);
  thread = g_thread_new ("signal", worker, obj);
  deadline = g_get_monotonic_time () + 5 * G_TIME_SPAN_SECOND;
  while (!ready && g_cond_wait_until (&cond, &lock, deadline))
    ;
  g_assert_true (ready);
  g_mutex_unlock (&lock);
  g_assert_true (g_thread_join (thread) == obj);
  g_object_unref (file);
  g_object_unref (obj);
  g_timer_destroy (timer);
  g_cond_clear (&cond);
  g_mutex_clear (&lock);
  g_print ("PASS: GLib %u.%u.%u file, module, regex, object, timer, timeout, worker\n",
           glib_major_version, glib_minor_version, glib_micro_version);
  return 0;
}
