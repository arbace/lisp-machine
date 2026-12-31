/* Functions of our own to look at in three languages (plan/USER.md): read on the disk as a unit that is preprocessed already. */

/* A list that is always in order: each new node walks past the smaller ones and stands before the first that is not. `ranked` hangs an
   array's numbers in, one after the other, and adds up each number times its place. */
struct node { long value; struct node *next; };

static void insert(struct node **place, struct node *fresh)
{
	while (*place && (*place)->value < fresh->value)
		place = &(*place)->next;
	fresh->next = *place;
	*place = fresh;
}

long ranked(const long *numbers, int count, struct node *room)
{
	struct node *first = 0;
	long sum = 0, place = 1;

	for (int i = 0; i < count; i++) {
		room[i].value = numbers[i];
		insert(&first, &room[i]);
	}
	for (struct node *n = first; n; n = n->next)
		sum += n->value * place++;
	return sum;
}

/* How many bits of a number are set: it is halved until nothing is left, and each odd one on the way counts. */
int ones(unsigned long number)
{
	int count = 0;

	for (; number > 0; number /= 2)
		count += number % 2;
	return count;
}
