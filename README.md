# Morse Code Transmitter (on DE1-SoC)

## Overview
This project implements a **Morse code transmitter** on the DE1-SoC FPGA board using **Verilog** and a **finite state machine (FSM)**. The circuit takes as input a letter of the alphabet and outputs the corresponding Morse code sequence on an LED, with short pulses (dots) and long pulses (dashes) represented using timed intervals.
This work was completed as part of an academic laboratory assignment and is presented here for **demonstration and portfolio purposes only**.

## System Design
### Inputs
- **SW[2:0]** – Letter selection (A–H encoded in binary).  
- **KEY1** – Transmit (start sending Morse code).  
- **KEY0** – Synchronous reset.  

### Outputs
- **LEDR0** – Morse code output signal (blinks for dots and dashes).  

### Components
- **Half-second counter**: Generates a 0.5s enable pulse from the system clock.  
- **FSM**: Controls the transmission process (idle, load, transmit, finish).  
- **Shift register**: Stores dot/dash patterns for each letter.  
- **Length counter**: Stores the number of symbols in the selected Morse code.  

### Operation
1. User selects a letter with `SW[2:0]`.  
2. Pressing `KEY1` loads the shift register with the letter’s Morse code pattern.  
3. FSM shifts out bits one at a time:  
   - `0` = dot (0.5s pulse)  
   - `1` = dash (1.5s pulse)  
4. FSM keeps LEDR0 active for the correct time, then shifts to the next symbol.  
5. Transmission completes after all symbols are sent, then FSM returns to idle.  

## Example Encoding
A = .- (01)
B = -... (1000)
C = -.-. (1010)
D = -.. (100)
E = . (0)
F = ..-. (0010)
G = --. (110)
H = .... (0000)


<img width="508" height="548" alt="image" src="https://github.com/user-attachments/assets/1d958a15-1f1a-4369-bf98-7a17a9aa821a" />


## Academic Note
This project was completed as part of a lab course work.
The code and results are provided for **portfolio and demonstration purposes only**. Redistribution or reuse for coursework is not permitted.
