// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title TaxEscrow
 * @dev Fideicomiso Tributario para automatizar la reserva de impuestos en COPW.
 */
contract TaxEscrow is Ownable, ReentrancyGuard {
    
    IERC20 public copwToken;
    uint256 public constant TAX_BASIS_POINTS = 1500; // 15% (Ganancia Ocasional)
    uint256 public constant LOCK_PERIOD = 365 days; // Tiempo de protección tributaria

    struct TaxDeposit {
        uint256 amount;
        uint256 timestamp;
        bool released;
    }

    mapping(address => TaxDeposit[]) public userDeposits;
    address public dianWallet;

    event TaxDeposited(address indexed user, uint256 amount, uint256 lockUntil);
    event TaxReleasedToDIAN(address indexed user, uint256 amount);
    event TaxReclaimedByUser(address indexed user, uint256 amount);

    constructor(address _copwToken, address _dianWallet, address _initialOwner) Ownable(_initialOwner) {
        copwToken = IERC20(_copwToken);
        dianWallet = _dianWallet;
    }

    /**
     * @dev El usuario deposita la utilidad total, el contrato retiene el 15% y devuelve el resto.
     * O el usuario deposita solo el 15% para ahorro.
     * En esta versión, el usuario deposita directamente la porción de impuesto calculada.
     */
    function depositTax(uint256 _amount) external nonReentrant {
        require(_amount > 0, "Amount must be greater than 0");
        
        // Transferir COPW del usuario al contrato
        require(copwToken.transferFrom(msg.sender, address(this), _amount), "Transfer failed");

        userDeposits[msg.sender].push(TaxDeposit({
            amount: _amount,
            timestamp: block.timestamp,
            released: false
        }));

        emit TaxDeposited(msg.sender, _amount, block.timestamp + LOCK_PERIOD);
    }

    /**
     * @dev La autoridad (DIAN) o el Admin retiran los fondos para pago de impuestos oficial.
     */
    function releaseToDIAN(address _user, uint256 _depositIndex) external onlyOwner nonReentrant {
        TaxDeposit storage deposit = userDeposits[_user][_depositIndex];
        require(!deposit.released, "Already released");
        
        deposit.released = true;
        require(copwToken.transfer(dianWallet, deposit.amount), "Transfer to DIAN failed");

        emit TaxReleasedToDIAN(_user, deposit.amount);
    }

    /**
     * @dev El usuario reclama sus fondos si ha pasado un año y no fueron usados.
     */
    function reclaimFunds(uint256 _depositIndex) external nonReentrant {
        TaxDeposit storage deposit = userDeposits[msg.sender][_depositIndex];
        require(!deposit.released, "Already released");
        require(block.timestamp >= deposit.timestamp + LOCK_PERIOD, "Funds are still locked for tax season");

        uint256 amount = deposit.amount;
        deposit.released = true;
        require(copwToken.transfer(msg.sender, amount), "Reclaim transfer failed");

        emit TaxReclaimedByUser(msg.sender, amount);
    }

    /**
     * @dev Permite actualizar la billetera de la DIAN.
     */
    function updateDianWallet(address _newWallet) external onlyOwner {
        dianWallet = _newWallet;
    }
}
