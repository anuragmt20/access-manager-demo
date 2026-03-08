// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title WhitelistDApp
 * @dev Whitelist management contract for Arbitrum Sepolia
 * @author Demo Project
 */
contract WhitelistDApp {

    address public admin;
    
    struct WhitelistedUser {
        bool isWhitelisted;
        uint256 grantedAt;
        string label; // optional label for the address
    }

    mapping(address => WhitelistedUser) public whitelist;
    address[] public whitelistedAddresses;

    // Events
    event AccessGranted(address indexed user, uint256 timestamp, string label);
    event AccessRevoked(address indexed user, uint256 timestamp);
    event AdminTransferred(address indexed oldAdmin, address indexed newAdmin);
    event DemoActionPerformed(address indexed user, string action, uint256 timestamp);

    modifier onlyAdmin() {
        require(msg.sender == admin, "WhitelistDApp: Caller is not admin");
        _;
    }

    modifier onlyWhitelisted() {
        require(whitelist[msg.sender].isWhitelisted, "WhitelistDApp: Caller is not whitelisted");
        _;
    }

    constructor() {
        admin = msg.sender;
        // Auto-whitelist admin
        _grantAccess(msg.sender, "Admin");
    }

    // ─── Admin Functions ───────────────────────────────────────────────

    /**
     * @dev Grant whitelist access to an address
     */
    function grantAccess(address _user, string calldata _label) external onlyAdmin {
        require(_user != address(0), "WhitelistDApp: Zero address");
        _grantAccess(_user, _label);
    }

    /**
     * @dev Grant access to multiple addresses at once
     */
    function batchGrantAccess(address[] calldata _users, string[] calldata _labels) external onlyAdmin {
        require(_users.length == _labels.length, "WhitelistDApp: Array length mismatch");
        for (uint256 i = 0; i < _users.length; i++) {
            if (_users[i] != address(0)) {
                _grantAccess(_users[i], _labels[i]);
            }
        }
    }

    /**
     * @dev Revoke whitelist access from an address
     */
    function revokeAccess(address _user) external onlyAdmin {
        require(whitelist[_user].isWhitelisted, "WhitelistDApp: Address not whitelisted");
        require(_user != admin, "WhitelistDApp: Cannot revoke admin access");
        whitelist[_user].isWhitelisted = false;
        emit AccessRevoked(_user, block.timestamp);
    }

    /**
     * @dev Transfer admin role to a new address
     */
    function transferAdmin(address _newAdmin) external onlyAdmin {
        require(_newAdmin != address(0), "WhitelistDApp: Zero address");
        address oldAdmin = admin;
        admin = _newAdmin;
        _grantAccess(_newAdmin, "Admin");
        emit AdminTransferred(oldAdmin, _newAdmin);
    }

    /**
     * @dev Update label for a whitelisted address
     */
    function updateLabel(address _user, string calldata _label) external onlyAdmin {
        require(whitelist[_user].isWhitelisted, "WhitelistDApp: Address not whitelisted");
        whitelist[_user].label = _label;
    }

    // ─── Public View Functions ──────────────────────────────────────────

    /**
     * @dev Check if an address is whitelisted
     */
    function isWhitelisted(address _user) external view returns (bool) {
        return whitelist[_user].isWhitelisted;
    }

    /**
     * @dev Get full whitelist info for an address
     */
    function getUserInfo(address _user) external view returns (
        bool _isWhitelisted,
        uint256 _grantedAt,
        string memory _label
    ) {
        WhitelistedUser memory user = whitelist[_user];
        return (user.isWhitelisted, user.grantedAt, user.label);
    }

    /**
     * @dev Get total number of addresses ever whitelisted
     */
    function getTotalWhitelisted() external view returns (uint256) {
        return whitelistedAddresses.length;
    }

    /**
     * @dev Get all whitelisted addresses (paginated)
     */
    function getWhitelistedAddresses(uint256 _offset, uint256 _limit) 
        external view returns (address[] memory) 
    {
        uint256 total = whitelistedAddresses.length;
        if (_offset >= total) return new address[](0);
        
        uint256 end = _offset + _limit;
        if (end > total) end = total;
        
        address[] memory result = new address[](end - _offset);
        for (uint256 i = _offset; i < end; i++) {
            result[i - _offset] = whitelistedAddresses[i];
        }
        return result;
    }

    /**
     * @dev Get active whitelist count
     */
    function getActiveWhitelistCount() external view returns (uint256 count) {
        for (uint256 i = 0; i < whitelistedAddresses.length; i++) {
            if (whitelist[whitelistedAddresses[i]].isWhitelisted) {
                count++;
            }
        }
    }

    // ─── Demo Functions (only for whitelisted users) ────────────────────

    /**
     * @dev Demo: Cast a vote (whitelisted only)
     */
    function castVote(string calldata _option) external onlyWhitelisted returns (string memory) {
        emit DemoActionPerformed(msg.sender, string(abi.encodePacked("vote:", _option)), block.timestamp);
        return string(abi.encodePacked("Vote cast for: ", _option));
    }

    /**
     * @dev Demo: Mint a token (whitelisted only)
     */
    function mintToken() external onlyWhitelisted returns (uint256 tokenId) {
        tokenId = uint256(keccak256(abi.encodePacked(msg.sender, block.timestamp))) % 1000000;
        emit DemoActionPerformed(msg.sender, "mint", block.timestamp);
        return tokenId;
    }

    /**
     * @dev Demo: Submit a proposal (whitelisted only)
     */
    function submitProposal(string calldata _proposal) external onlyWhitelisted returns (bool) {
        emit DemoActionPerformed(msg.sender, string(abi.encodePacked("proposal:", _proposal)), block.timestamp);
        return true;
    }

    /**
     * @dev Demo: Claim reward (whitelisted only)
     */
    function claimReward() external onlyWhitelisted returns (uint256 amount) {
        amount = (uint256(keccak256(abi.encodePacked(msg.sender, block.timestamp))) % 100) + 1;
        emit DemoActionPerformed(msg.sender, "claim_reward", block.timestamp);
        return amount;
    }

    // ─── Internal ───────────────────────────────────────────────────────

    function _grantAccess(address _user, string memory _label) internal {
        if (!whitelist[_user].isWhitelisted) {
            // Only push if not previously tracked
            bool found = false;
            for (uint256 i = 0; i < whitelistedAddresses.length; i++) {
                if (whitelistedAddresses[i] == _user) { found = true; break; }
            }
            if (!found) whitelistedAddresses.push(_user);
        }
        whitelist[_user] = WhitelistedUser({
            isWhitelisted: true,
            grantedAt: block.timestamp,
            label: _label
        });
        emit AccessGranted(_user, block.timestamp, _label);
    }
}
