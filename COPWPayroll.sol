// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title COPWPayroll
 * @dev Gestión de nómina programable en COPW con deducciones automáticas de ley.
 */
contract COPWPayroll is Ownable, ReentrancyGuard {
    
    IERC20 public copwToken;
    
    // Deducciones de ley (Empleado): Salud 4% + Pensión 4% = 8%
    uint256 public constant SOCIAL_SECURITY_BPS = 800; // 8% en basis points
    
    struct Employee {
        uint256 salary;
        bool isActive;
        string name;
    }

    mapping(address => Employee) public employees;
    address[] public employeeList;
    
    address public healthTreasury;
    address public pensionTreasury;

    event EmployeeSet(address indexed employee, string name, uint256 salary);
    event SalaryPaid(address indexed employee, uint256 netAmount, uint256 deductions);
    event TreasuryUpdated(address health, address pension);

    constructor(address _copwToken, address _health, address _pension, address _initialOwner) Ownable(_initialOwner) {
        copwToken = IERC20(_copwToken);
        healthTreasury = _health;
        pensionTreasury = _pension;
    }

    /**
     * @dev Agrega o actualiza un empleado.
     */
    function setEmployee(address _employee, uint256 _salary, string memory _name, bool _active) external onlyOwner {
        if (employees[_employee].salary == 0) {
            employeeList.push(_employee);
        }
        employees[_employee] = Employee(_salary, _active, _name);
        emit EmployeeSet(_employee, _name, _salary);
    }

    /**
     * @dev Paga el salario a un único empleado calculando deducciones.
     */
    function paySingleEmployee(address _employee) public onlyOwner nonReentrant {
        Employee storage emp = employees[_employee];
        require(emp.isActive, "Employee is not active");
        require(emp.salary > 0, "Salary not set");

        uint256 gross = emp.salary;
        uint256 totalDeductions = (gross * SOCIAL_SECURITY_BPS) / 10000;
        uint256 netAmount = gross - totalDeductions;

        // Dividir las deducciones
        uint256 halfDeduction = totalDeductions / 2;

        // Transferencias
        require(copwToken.transferFrom(msg.sender, _employee, netAmount), "Salary transfer failed");
        require(copwToken.transferFrom(msg.sender, healthTreasury, halfDeduction), "Health transfer failed");
        require(copwToken.transferFrom(msg.sender, pensionTreasury, halfDeduction), "Pension transfer failed");

        emit SalaryPaid(_employee, netAmount, totalDeductions);
    }

    /**
     * @dev Paga a todos los empleados activos de la lista.
     * Nota: En listas muy largas, esto puede fallar por límite de gas (usar con precaución).
     */
    function payAllEmployees() external onlyOwner {
        for (uint256 i = 0; i < employeeList.length; i++) {
            address empAddr = employeeList[i];
            if (employees[empAddr].isActive) {
                paySingleEmployee(empAddr);
            }
        }
    }

    /**
     * @dev Actualiza las billeteras de tesorería.
     */
    function updateTreasury(address _health, address _pension) external onlyOwner {
        healthTreasury = _health;
        pensionTreasury = _pension;
        emit TreasuryUpdated(_health, _pension);
    }

    /**
     * @dev Obtener cantidad de empleados registrados.
     */
    function getEmployeeCount() public view returns (uint256) {
        return employeeList.length;
    }
}
