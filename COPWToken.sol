// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title COPWToken
 * @dev Simulación del token COPW de Wenia (Bancolombia).
 * Token estable atado 1:1 al Peso Colombiano (COP).
 */
contract COPWToken is ERC20, ERC20Burnable, Ownable {
    
    // Evento para rastrear depósitos bancarios que generan tokens
    event DepositProcessed(address indexed user, uint256 amount, string txReference);
    // Evento para rastrear retiros que queman tokens
    event WithdrawalProcessed(address indexed user, uint256 amount, string bankAccount);

    /**
     * @dev Constructor que inicializa el token y asigna el propietario (Wenia/Bank).
     */
    constructor(address initialOwner) 
        ERC20("Wenia COP", "COPW") 
        Ownable(initialOwner) 
    {}

    /**
     * @dev Función para emitir tokens (Mint). 
     * Solo puede ser llamada por el propietario (Wenia) tras verificar el depósito en fiat.
     * @param to Dirección del usuario que recibe los tokens.
     * @param amount Cantidad de tokens a emitir (en wei).
     * @param txReference Referencia del depósito bancario.
     */
    function mint(address to, uint256 amount, string memory txReference) public onlyOwner {
        _mint(to, amount);
        emit DepositProcessed(to, amount, txReference);
    }

    /**
     * @dev Función para retirar fondos (Burn).
     * El usuario quema sus tokens para recibir pesos en su cuenta bancaria Bancolombia.
     * @param amount Cantidad de tokens a quemar.
     * @param bankAccount Número de cuenta Bancolombia para el retiro.
     */
    function withdrawToBank(uint256 amount, string memory bankAccount) public {
        _burn(msg.sender, amount);
        emit WithdrawalProcessed(msg.sender, amount, bankAccount);
    }

    /**
     * @dev Los decimales se mantienen en 18 (estándar de Polygon/Ethereum).
     * 1 COPW = 10^18 units.
     */
    function decimals() public view virtual override returns (uint8) {
        return 18;
    }
}
