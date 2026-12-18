class guest():
    def __init__(self, id: int, next: 'guest'):
        self.id = id
        self.next = next
    
    def set_attr(self, id: int):
        self.id = id
        if self.id > 0:
            print(f"Guest ID is positive: {self.id}")
        return self.id

class guest_list():
    def __init__(self):
        self.head = None
        self.current = None
        self.tail = None

    def add_guest(self, id: int):
        guest_instance = guest(id, None)
        if not self.head:
            self.head = guest_instance
            self.current = guest_instance
            self.tail = guest_instance
        else:
            self.current.next = guest_instance
            self.current = guest_instance
            self.tail = guest_instance
        return guest_instance
    
    def append_guest(self, id: int):
        guest_instance = guest(id, None)
        if not self.head:
            self.head = guest_instance
            self.current = guest_instance
            self.tail = guest_instance
        else:
            self.tail.next = guest_instance
            self.tail = guest_instance
        return guest_instance
    
    def rotate_guests(self, k: int):
        if not self.head or not self.head.next or k <= 0:
            return

        tail = self.head
        length = 1
        while tail.next:
            tail = tail.next
            length += 1

        k %= length
        if k == 0:
            self.tail = tail
            return

        tail.next = self.head
        steps_to_new_tail = length - k - 1
        new_tail = self.head
        for _ in range(steps_to_new_tail):
            new_tail = new_tail.next

        self.head = new_tail.next
        new_tail.next = None
        self.tail = new_tail

    def print_guests(self):
        current = self.head
        values = []
        while current:
            values.append(str(current.id))
            current = current.next
        print(" -> ".join(values))

if __name__ == "__main__":
    guests = guest_list()
    for i in range(5):
        guests.append_guest(i)

    print("Before rotate:")
    guests.print_guests()

    guests.rotate_guests(2)

    print("After rotate:")
    guests.print_guests()