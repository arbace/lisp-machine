/* What stands about a function defined at the prompt (init/module.ae): it is computed by the kernel whenever /sys/module/NAME/parameters/answer is read,
 * with the n written beside it. One object for every name, so that the kernel's headers are read once a session: `work`, which calls the function,
 * and the versions are in small objects of each module's own, and the name in __this_module, KBUILD_MODNAME here, is written over. */
#define INCLUDE_VERMAGIC
#include <linux/module.h>
#include <linux/vermagic.h>

int work(int n);

static int n;
module_param(n, int, 0644);

static int answer(char *to, const struct kernel_param *p)
{
	return scnprintf(to, PAGE_SIZE, "%d\n", work(n));
}

static const struct kernel_param_ops answer_ops = { .get = answer };
module_param_cb(answer, &answer_ops, NULL, 0444);

int init_module(void)
{
	printk(KERN_INFO "%s: in\n", __this_module.name);
	return 0;
}

void cleanup_module(void)
{
	printk(KERN_INFO "%s: out\n", __this_module.name);
}

#define MODULE_ENDS
/* What the loader looks for in a module: its name, and the functions that begin and end it. Included where struct module is complete and
   KBUILD_MODNAME is a string; MODULE_ENDS is defined where the module has a cleanup_module. */
int init_module(void);
#ifdef MODULE_ENDS
void cleanup_module(void);
#endif

extern struct module __this_module;
struct module __this_module
	__attribute__((section(".gnu.linkonce.this_module"), used, externally_visible, visibility("default"))) = {
	.name = KBUILD_MODNAME,
	.init = init_module,
#ifdef MODULE_ENDS
	.exit = cleanup_module,
#endif
};

MODULE_INFO(vermagic, VERMAGIC_STRING);
MODULE_LICENSE("GPL");
