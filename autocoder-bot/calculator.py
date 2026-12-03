def add(a: float, b: float) -> float:
    """Returns the sum of a and b."""
    return a + b


def subtract(a: float, b: float) -> float:
    """Returns the difference of a and b."""
    return a - b


def multiply(a: float, b: float) -> float:
    """Returns the product of a and b."""
    return a * b


def divide(a: float, b: float) -> float:
    """Returns the quotient of a and b. Raises ValueError if b is zero."""
    if b == 0:
        raise ValueError("Cannot divide by zero")
    return a / b


def main() -> None:
    """Main function for the command-line calculator."""
    while True:
        try:
            a = float(input("Enter the first number: "))
            b = float(input("Enter the second number: "))
            operator = input("Enter an operator (+, -, *, /): ").strip()
            if operator == '+':
                print(f'Result: {add(a, b)}')
            elif operator == '-':
                print(f'Result: {subtract(a, b)}')
            elif operator == '*':
                print(f'Result: {multiply(a, b)}')
            elif operator == '/':
                print(f'Result: {divide(a, b)}')
            else:
                print("Invalid operator. Please try again.")
            break
        except ValueError as e:
            print(f'Error: {e}. Please try again.')


if __name__ == "__main__":
    main()
