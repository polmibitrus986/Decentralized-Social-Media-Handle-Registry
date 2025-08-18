# 🚀 Decentralized Social Media Handle Registry

A Clarity smart contract for registering unique social media handles as NFTs on the Stacks blockchain.

## 🌟 Features

- 🎯 **Unique Handle Registration**: Mint NFT-based usernames that are truly yours
- 💰 **Fee-Based System**: Customizable registration fees to prevent spam
- 🔄 **Transfer Support**: Transfer handles between users seamlessly
- 📝 **Profile URLs**: Link your handle to external profiles
- 🔥 **Handle Burning**: Permanently destroy handles you no longer need
- ⚙️ **Admin Controls**: Contract owner can adjust fees and handle length limits

## 📋 Contract Details

### Handle Requirements
- **Length**: 3-32 characters by default
- **Characters**: Letters (a-z, A-Z), numbers (0-9), hyphens (-), and underscores (_)
- **Uniqueness**: Each handle can only be owned by one address

### Default Settings
- **Registration Fee**: 1 STX (1,000,000 microSTX)
- **Min Length**: 3 characters
- **Max Length**: 32 characters

## 🛠️ Usage

### Register a Handle
```clarity
(contract-call? .social-handle-registry register-handle "myhandle")
```

### Transfer a Handle
```clarity
(contract-call? .social-handle-registry transfer-handle "myhandle" 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Update Profile URL
```clarity
(contract-call? .social-handle-registry update-profile-url "myhandle" "https://myprofile.com")
```

### Check Handle Availability
```clarity
(contract-call? .social-handle-registry is-handle-available "myhandle")
```

### Get Handle Owner
```clarity
(contract-call? .social-handle-registry get-handle-owner "myhandle")
```

### Get Owner's Handle
```clarity
(contract-call? .social-handle-registry get-owner-handle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## 👑 Admin Functions

### Set Registration Fee
```clarity
(contract-call? .social-handle-registry set-registration-fee u2000000)
```

### Set Handle Length Limits
```clarity
(contract-call? .social-handle-registry set-handle-length-limits u2 u50)
```

## 📖 Read-Only Functions

- `get-handle-owner`: Get the owner of a specific handle
- `get-owner-handle`: Get the handle owned by a specific address
- `get-handle-metadata`: Get metadata for a handle (creation time, profile URL)
- `get-registration-fee`: Get current registration fee
- `get-handle-length-limits`: Get min/max handle length requirements
- `is-handle-available`: Check if a handle is available for registration
- `is-valid-handle`: Validate handle format and length

## 🔧 Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet)
- Node.js (for testing)

### Testing
```bash
clarinet test
```

### Deploy
```bash
clarinet deploy
```

## 🎯 Use Cases

- 🌐 **Social Media**: Universal usernames across platforms
- 🎮 **Gaming**: Unique player identities
- 💼 **Professional Networking**: Verifiable professional handles
- 🛍️ **E-commerce**: Branded merchant handles
- 📱 **DApps**: Unified user identity across applications

## 📄 License

MIT License - Feel free to build amazing things! 🚀

## 🤝 Contributing

Contributions welcome! Please read our contributing guidelines before submitting PRs.

---

*Built with ❤️ on Stacks blockchain*
